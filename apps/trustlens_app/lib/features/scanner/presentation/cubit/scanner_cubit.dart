import 'package:bloc/bloc.dart';
import 'package:core/core.dart';
import 'package:equatable/equatable.dart';
import '../../../analysis/domain/models/scan_enums.dart';

import '../../../analysis/domain/models/scan_input.dart';
import '../../../analysis/domain/repositories/analysis_repository.dart';
import '../../../capture/data/qr_scanner.dart';
import '../../../capture/data/text_scanner.dart';
import '../../../demo/demo_scenarios.dart';

enum ScannerStatus { idle, scanning, analyzing, success, failure }

/// Which image-capture flow is currently running, so the view can show the
/// spinner on the right control.
enum CaptureKind { qr, text }

class ScannerState extends Equatable {
  const ScannerState({
    this.status = ScannerStatus.idle,
    this.inputType = ScanInputType.text,
    this.text = '',
    this.resultId,
    this.failure,
    this.capture,
  });

  final ScannerStatus status;
  final ScanInputType inputType;
  final String text;
  final String? resultId;
  final Failure? failure;

  /// The capture flow in progress while [status] is [ScannerStatus.scanning].
  final CaptureKind? capture;

  bool get canAnalyze =>
      status != ScannerStatus.analyzing &&
      status != ScannerStatus.scanning &&
      text.trim().isNotEmpty;

  /// True while an image is being picked and read.
  bool get isScanning => status == ScannerStatus.scanning;

  /// True while [kind] specifically is running.
  bool isCapturing(CaptureKind kind) => isScanning && capture == kind;

  ScannerState copyWith({
    ScannerStatus? status,
    ScanInputType? inputType,
    String? text,
    String? resultId,
    Failure? failure,
    CaptureKind? capture,
    bool clearResult = false,
    bool clearFailure = false,
    bool clearCapture = false,
  }) {
    return ScannerState(
      status: status ?? this.status,
      inputType: inputType ?? this.inputType,
      text: text ?? this.text,
      resultId: clearResult ? null : (resultId ?? this.resultId),
      failure: clearFailure ? null : (failure ?? this.failure),
      capture: clearCapture ? null : (capture ?? this.capture),
    );
  }

  @override
  List<Object?> get props => [
    status,
    inputType,
    text,
    resultId,
    failure,
    capture,
  ];
}

/// Drives the scam-scanner screen: input selection, running an analysis via the
/// repository, and surfacing the result id for navigation.
class ScannerCubit extends Cubit<ScannerState> {
  ScannerCubit(
    this._repository, {
    QrScanner? qrScanner,
    TextScanner? textScanner,
  }) : _qrScanner = qrScanner,
       _textScanner = textScanner,
       super(const ScannerState());

  final AnalysisRepository _repository;
  final QrScanner? _qrScanner;
  final TextScanner? _textScanner;

  /// Whether QR-image capture is wired in on this build; the screen hides the
  /// affordance when it is not.
  bool get canScanQr => _qrScanner != null;

  /// Whether on-device OCR is available on this platform/build.
  bool get canScanText => _textScanner != null;

  void setInputType(ScanInputType type) =>
      emit(state.copyWith(inputType: type));

  void setText(String value) => emit(state.copyWith(text: value));

  void loadScenario(DemoScenario scenario) => emit(
    state.copyWith(
      inputType: scenario.inputType,
      text: scenario.content,
      status: ScannerStatus.idle,
      clearResult: true,
      clearFailure: true,
    ),
  );

  void clear() => emit(const ScannerState());

  /// Resets transient status after navigation so re-entering the screen does
  /// not re-trigger a listener.
  void acknowledge() => emit(state.copyWith(status: ScannerStatus.idle));

  /// Prefills the field with content captured elsewhere (e.g. the live camera
  /// QR scanner), as [type], for the user to review before analysing.
  void applyCapturedText(String payload, ScanInputType type) => emit(
    state.copyWith(
      inputType: type,
      text: payload,
      status: ScannerStatus.idle,
      clearResult: true,
      clearFailure: true,
      clearCapture: true,
    ),
  );

  /// Picks an image and decodes a QR code. The payload prefills the field as a
  /// [ScanInputType.qrCode] for review; it is never opened or followed.
  Future<void> scanQrCode() {
    final scanner = _qrScanner;
    if (scanner == null) return Future.value();
    return _capture(
      CaptureKind.qr,
      scanner.scanFromGallery,
      ScanInputType.qrCode,
    );
  }

  /// Picks an image and recognises text (OCR). The text prefills the field as a
  /// [ScanInputType.screenshot] for review. Untrusted data; not acted on.
  Future<void> scanText({bool fromCamera = false}) {
    final scanner = _textScanner;
    if (scanner == null) return Future.value();
    return _capture(
      CaptureKind.text,
      fromCamera ? scanner.scanFromCamera : scanner.scanFromGallery,
      ScanInputType.screenshot,
    );
  }

  /// Shared image-capture flow. [run] returns null when the picker is
  /// cancelled, an [Ok] whose payload prefills the field as [resultType], or an
  /// [Err] whose failure is shown.
  Future<void> _capture(
    CaptureKind kind,
    Future<Result<String, Failure>?> Function() run,
    ScanInputType resultType,
  ) async {
    if (state.isScanning || state.status == ScannerStatus.analyzing) return;
    emit(
      state.copyWith(
        status: ScannerStatus.scanning,
        capture: kind,
        clearFailure: true,
      ),
    );

    final outcome = await run();
    if (outcome == null) {
      emit(state.copyWith(status: ScannerStatus.idle, clearCapture: true));
      return;
    }

    emit(
      outcome.fold(
        (payload) => state.copyWith(
          status: ScannerStatus.idle,
          inputType: resultType,
          text: payload,
          clearResult: true,
          clearFailure: true,
          clearCapture: true,
        ),
        (failure) => state.copyWith(
          status: ScannerStatus.failure,
          failure: failure,
          clearCapture: true,
        ),
      ),
    );
  }

  Future<void> analyze() async {
    if (!state.canAnalyze) return;
    emit(
      state.copyWith(
        status: ScannerStatus.analyzing,
        clearFailure: true,
        clearResult: true,
      ),
    );

    final input = ScanInput(type: state.inputType, content: state.text);
    final result = await _repository.analyze(input);

    emit(
      result.fold(
        (r) => state.copyWith(
          status: ScannerStatus.success,
          resultId: r.analysisId,
        ),
        (f) => state.copyWith(status: ScannerStatus.failure, failure: f),
      ),
    );
  }
}
