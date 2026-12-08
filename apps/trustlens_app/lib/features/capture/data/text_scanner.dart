import 'package:core/core.dart';

import '../domain/text_recognizer.dart';
import 'image_picker_service.dart';

/// Picks an image and recognises text (OCR) from it. Returns null if the user
/// cancels the picker, otherwise the recognised text or a [Failure].
class TextScanner {
  const TextScanner({required this.picker, required this.recognizer});

  final ImagePickerService picker;
  final TextRecognizer recognizer;

  Future<Result<String, Failure>?> scanFromGallery() =>
      _scan(fromCamera: false);

  Future<Result<String, Failure>?> scanFromCamera() => _scan(fromCamera: true);

  Future<Result<String, Failure>?> _scan({required bool fromCamera}) async {
    try {
      final bytes = await picker.pickImageBytes(fromCamera: fromCamera);
      if (bytes == null) return null;
      return recognizer.recognize(bytes);
    } on Object catch (e) {
      return Err(
        CaptureFailure('Image capture is not available here.', cause: e),
      );
    }
  }
}
