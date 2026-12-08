import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/capture/data/image_picker_service.dart';
import 'package:trustlens_app/features/capture/data/text_scanner.dart';
import 'package:trustlens_app/features/capture/data/unsupported_text_recognizer.dart';
import 'package:trustlens_app/features/capture/domain/text_recognizer.dart';

void main() {
  final bytes = Uint8List.fromList(const [1, 2, 3, 4]);

  group('UnsupportedTextRecognizer', () {
    test('fails with a CaptureFailure carrying its message', () async {
      const recognizer = UnsupportedTextRecognizer('no engine here');

      final result = await recognizer.recognize(bytes);

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CaptureFailure>());
      expect(result.failureOrNull?.message, 'no engine here');
    });
  });

  group('TextScanner', () {
    test('recognises text from the picked image', () async {
      final scanner = TextScanner(
        picker: _FakePicker(bytes),
        recognizer: _FakeRecognizer(const Ok('Dear customer, your parcel…')),
      );

      final result = await scanner.scanFromGallery();

      expect(result, isNotNull);
      expect(result!.valueOrNull, 'Dear customer, your parcel…');
    });

    test('returns null when the user cancels the picker', () async {
      final scanner = TextScanner(
        picker: _FakePicker(null),
        recognizer: _FakeRecognizer(const Ok('unused')),
      );

      expect(await scanner.scanFromGallery(), isNull);
    });

    test('propagates a recogniser failure', () async {
      final scanner = TextScanner(
        picker: _FakePicker(bytes),
        recognizer: _FakeRecognizer(
          const Err(
            CaptureFailure('No readable text was found in that image.'),
          ),
        ),
      );

      final result = await scanner.scanFromGallery();

      expect(result!.failureOrNull, isA<CaptureFailure>());
    });

    test('wraps a picker exception as a CaptureFailure', () async {
      final scanner = TextScanner(
        picker: _ThrowingPicker(),
        recognizer: _FakeRecognizer(const Ok('unused')),
      );

      final result = await scanner.scanFromGallery();

      expect(result!.failureOrNull, isA<CaptureFailure>());
    });
  });
}

class _FakePicker implements ImagePickerService {
  _FakePicker(this._bytes);
  final Uint8List? _bytes;

  @override
  Future<Uint8List?> pickImageBytes({bool fromCamera = false}) async => _bytes;
}

class _ThrowingPicker implements ImagePickerService {
  @override
  Future<Uint8List?> pickImageBytes({bool fromCamera = false}) async =>
      throw StateError('no picker on this platform');
}

class _FakeRecognizer implements TextRecognizer {
  _FakeRecognizer(this._result);
  final Result<String, Failure> _result;

  @override
  Future<Result<String, Failure>> recognize(Uint8List imageBytes) async =>
      _result;
}
