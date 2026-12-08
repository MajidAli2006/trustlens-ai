import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/analysis/domain/models/analysis_record.dart';
import 'package:trustlens_app/features/analysis/domain/models/analysis_result.dart';
import 'package:trustlens_app/features/analysis/domain/models/scan_enums.dart';
import 'package:trustlens_app/features/analysis/domain/models/scan_input.dart';
import 'package:trustlens_app/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:trustlens_app/features/capture/data/image_picker_service.dart';
import 'package:trustlens_app/features/capture/data/qr_scanner.dart';
import 'package:trustlens_app/features/capture/data/text_scanner.dart';
import 'package:trustlens_app/features/capture/domain/qr_decoder.dart';
import 'package:trustlens_app/features/capture/domain/text_recognizer.dart';
import 'package:trustlens_app/features/scanner/presentation/cubit/scanner_cubit.dart';

void main() {
  final bytes = Uint8List.fromList(const [9, 9, 9]);

  QrScanner qrScanner(Result<String, Failure> result, {bool cancel = false}) =>
      QrScanner(
        picker: _FakePicker(cancel ? null : bytes),
        decoder: _FakeQrDecoder(result),
      );

  TextScanner textScanner(
    Result<String, Failure> result, {
    bool cancel = false,
  }) => TextScanner(
    picker: _FakePicker(cancel ? null : bytes),
    recognizer: _FakeRecognizer(result),
  );

  group('ScannerCubit capture', () {
    test('exposes capabilities based on which scanners are wired in', () {
      final none = ScannerCubit(_FakeRepo());
      expect(none.canScanQr, isFalse);
      expect(none.canScanText, isFalse);

      final both = ScannerCubit(
        _FakeRepo(),
        qrScanner: qrScanner(const Ok('x')),
        textScanner: textScanner(const Ok('y')),
      );
      expect(both.canScanQr, isTrue);
      expect(both.canScanText, isTrue);
    });

    test('scanText prefills the field as a screenshot input', () async {
      final cubit = ScannerCubit(
        _FakeRepo(),
        textScanner: textScanner(const Ok('Your account will be suspended')),
      );

      await cubit.scanText();

      expect(cubit.state.status, ScannerStatus.idle);
      expect(cubit.state.inputType, ScanInputType.screenshot);
      expect(cubit.state.text, 'Your account will be suspended');
      expect(cubit.state.capture, isNull);
    });

    test('scanQrCode prefills the field as a QR input', () async {
      final cubit = ScannerCubit(
        _FakeRepo(),
        qrScanner: qrScanner(const Ok('https://example.com')),
      );

      await cubit.scanQrCode();

      expect(cubit.state.inputType, ScanInputType.qrCode);
      expect(cubit.state.text, 'https://example.com');
    });

    test('a capture failure surfaces without changing the text', () async {
      final cubit = ScannerCubit(
        _FakeRepo(),
        textScanner: textScanner(const Err(CaptureFailure('no text'))),
      );

      await cubit.scanText();

      expect(cubit.state.status, ScannerStatus.failure);
      expect(cubit.state.failure, isA<CaptureFailure>());
      expect(cubit.state.text, isEmpty);
    });

    test('cancelling the picker is a no-op', () async {
      final cubit = ScannerCubit(
        _FakeRepo(),
        textScanner: textScanner(const Ok('unused'), cancel: true),
      );

      await cubit.scanText();

      expect(cubit.state.status, ScannerStatus.idle);
      expect(cubit.state.text, isEmpty);
    });

    test('scanText without a text scanner does nothing', () async {
      final cubit = ScannerCubit(_FakeRepo());

      await cubit.scanText();

      expect(cubit.state, const ScannerState());
    });

    test('applyCapturedText prefills a live camera QR result', () {
      final cubit = ScannerCubit(_FakeRepo());

      cubit.applyCapturedText('https://pay.example', ScanInputType.qrCode);

      expect(cubit.state.inputType, ScanInputType.qrCode);
      expect(cubit.state.text, 'https://pay.example');
      expect(cubit.state.canAnalyze, isTrue);
    });
  });
}

class _FakePicker implements ImagePickerService {
  _FakePicker(this._bytes);
  final Uint8List? _bytes;

  @override
  Future<Uint8List?> pickImageBytes({bool fromCamera = false}) async => _bytes;
}

class _FakeQrDecoder implements QrDecoder {
  _FakeQrDecoder(this._result);
  final Result<String, Failure> _result;

  @override
  Future<Result<String, Failure>> decode(Uint8List imageBytes) async => _result;
}

class _FakeRecognizer implements TextRecognizer {
  _FakeRecognizer(this._result);
  final Result<String, Failure> _result;

  @override
  Future<Result<String, Failure>> recognize(Uint8List imageBytes) async =>
      _result;
}

/// The capture flows never call the repository, so these are unreachable.
class _FakeRepo implements AnalysisRepository {
  @override
  Future<Result<AnalysisResult, Failure>> analyze(ScanInput input) =>
      throw UnimplementedError();

  @override
  List<AnalysisRecord> get history => const [];

  @override
  Stream<List<AnalysisRecord>> watchHistory() => const Stream.empty();

  @override
  AnalysisRecord? recordById(String id) => null;

  @override
  void clear() {}
}
