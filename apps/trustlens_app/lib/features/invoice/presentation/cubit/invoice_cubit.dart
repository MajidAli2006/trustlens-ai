import 'package:bloc/bloc.dart';
import 'package:core/core.dart';
import 'package:equatable/equatable.dart';

import '../../../capture/data/text_scanner.dart';
import '../../demo/invoice_demos.dart';
import '../../domain/repositories/invoice_repository.dart';

enum InvoiceStatus { idle, scanning, verifying, success, failure }

class InvoiceState extends Equatable {
  const InvoiceState({
    this.status = InvoiceStatus.idle,
    this.text = '',
    this.resultId,
    this.failure,
  });

  final InvoiceStatus status;
  final String text;
  final String? resultId;
  final Failure? failure;

  /// True while an invoice photo is being picked and read (OCR).
  bool get isScanning => status == InvoiceStatus.scanning;

  bool get canVerify =>
      status != InvoiceStatus.verifying &&
      status != InvoiceStatus.scanning &&
      text.trim().length >= 10;

  InvoiceState copyWith({
    InvoiceStatus? status,
    String? text,
    String? resultId,
    Failure? failure,
    bool clearResult = false,
    bool clearFailure = false,
  }) {
    return InvoiceState(
      status: status ?? this.status,
      text: text ?? this.text,
      resultId: clearResult ? null : (resultId ?? this.resultId),
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, text, resultId, failure];
}

/// Drives the invoice verification screen: holds the pasted text, runs the
/// verification via the repository and surfaces the result id for navigation.
class InvoiceCubit extends Cubit<InvoiceState> {
  InvoiceCubit(this._repository, {TextScanner? textScanner})
    : _textScanner = textScanner,
      super(const InvoiceState());

  final InvoiceRepository _repository;
  final TextScanner? _textScanner;

  /// Whether reading an invoice from a photo (OCR) is available on this build.
  bool get canScanPhoto => _textScanner != null;

  void setText(String value) => emit(state.copyWith(text: value));

  /// Picks an invoice photo and reads its text (OCR), prefilling the field for
  /// review and editing before verifying. Untrusted data.
  Future<void> scanPhoto({bool fromCamera = false}) async {
    final scanner = _textScanner;
    if (scanner == null ||
        state.status == InvoiceStatus.scanning ||
        state.status == InvoiceStatus.verifying) {
      return;
    }
    emit(state.copyWith(status: InvoiceStatus.scanning, clearFailure: true));

    final outcome = fromCamera
        ? await scanner.scanFromCamera()
        : await scanner.scanFromGallery();
    if (outcome == null) {
      emit(state.copyWith(status: InvoiceStatus.idle));
      return;
    }

    emit(
      outcome.fold(
        (text) => state.copyWith(
          status: InvoiceStatus.idle,
          text: text,
          clearResult: true,
          clearFailure: true,
        ),
        (failure) =>
            state.copyWith(status: InvoiceStatus.failure, failure: failure),
      ),
    );
  }

  void loadDemo(InvoiceDemo demo) => emit(
    state.copyWith(
      text: demo.rawText,
      status: InvoiceStatus.idle,
      clearResult: true,
      clearFailure: true,
    ),
  );

  void clear() => emit(const InvoiceState());

  void acknowledge() => emit(state.copyWith(status: InvoiceStatus.idle));

  Future<void> verify() async {
    if (!state.canVerify) return;
    emit(
      state.copyWith(
        status: InvoiceStatus.verifying,
        clearFailure: true,
        clearResult: true,
      ),
    );

    final result = await _repository.verify(state.text);

    emit(
      result.fold(
        (r) => state.copyWith(status: InvoiceStatus.success, resultId: r.id),
        (f) => state.copyWith(status: InvoiceStatus.failure, failure: f),
      ),
    );
  }
}
