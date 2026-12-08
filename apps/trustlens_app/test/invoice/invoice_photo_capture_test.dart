import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/capture/data/image_picker_service.dart';
import 'package:trustlens_app/features/capture/data/text_scanner.dart';
import 'package:trustlens_app/features/capture/domain/text_recognizer.dart';
import 'package:trustlens_app/features/invoice/domain/models/invoice_verification_result.dart';
import 'package:trustlens_app/features/invoice/domain/repositories/invoice_repository.dart';
import 'package:trustlens_app/features/invoice/presentation/cubit/invoice_cubit.dart';

void main() {
  final bytes = Uint8List.fromList(const [1, 2, 3]);

  TextScanner scanner(Result<String, Failure> result, {bool cancel = false}) =>
      TextScanner(
        picker: _FakePicker(cancel ? null : bytes),
        recognizer: _FakeRecognizer(result),
      );

  group('InvoiceCubit photo OCR', () {
    test('canScanPhoto reflects whether a scanner is wired in', () {
      expect(InvoiceCubit(_FakeRepo()).canScanPhoto, isFalse);
      expect(
        InvoiceCubit(
          _FakeRepo(),
          textScanner: scanner(const Ok('x')),
        ).canScanPhoto,
        isTrue,
      );
    });

    test('scanPhoto prefills the field with recognised invoice text', () async {
      const invoice = 'Invoice INV-2042\nNorthwind Ltd\nSort code 01-02-03';
      final cubit = InvoiceCubit(
        _FakeRepo(),
        textScanner: scanner(const Ok(invoice)),
      );

      await cubit.scanPhoto();

      expect(cubit.state.status, InvoiceStatus.idle);
      expect(cubit.state.text, invoice);
      expect(cubit.state.canVerify, isTrue);
    });

    test('a failure surfaces without changing the text', () async {
      final cubit = InvoiceCubit(
        _FakeRepo(),
        textScanner: scanner(const Err(CaptureFailure('no text'))),
      );

      await cubit.scanPhoto();

      expect(cubit.state.status, InvoiceStatus.failure);
      expect(cubit.state.failure, isA<CaptureFailure>());
      expect(cubit.state.text, isEmpty);
    });

    test('cancelling the picker is a no-op', () async {
      final cubit = InvoiceCubit(
        _FakeRepo(),
        textScanner: scanner(const Ok('unused'), cancel: true),
      );

      await cubit.scanPhoto();

      expect(cubit.state.status, InvoiceStatus.idle);
      expect(cubit.state.text, isEmpty);
    });

    test('scanPhoto without a scanner does nothing', () async {
      final cubit = InvoiceCubit(_FakeRepo());

      await cubit.scanPhoto();

      expect(cubit.state, const InvoiceState());
    });
  });
}

class _FakePicker implements ImagePickerService {
  _FakePicker(this._bytes);
  final Uint8List? _bytes;

  @override
  Future<Uint8List?> pickImageBytes({bool fromCamera = false}) async => _bytes;
}

class _FakeRecognizer implements TextRecognizer {
  _FakeRecognizer(this._result);
  final Result<String, Failure> _result;

  @override
  Future<Result<String, Failure>> recognize(Uint8List imageBytes) async =>
      _result;
}

class _FakeRepo implements InvoiceRepository {
  @override
  Future<Result<InvoiceVerificationResult, Failure>> verify(
    String rawText, {
    String? supplierId,
  }) => throw UnimplementedError();

  @override
  List<InvoiceRecord> get history => const [];

  @override
  Stream<List<InvoiceRecord>> watchHistory() => const Stream.empty();

  @override
  InvoiceRecord? recordById(String id) => null;

  @override
  void clear() {}
}
