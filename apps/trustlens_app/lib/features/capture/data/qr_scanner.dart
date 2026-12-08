import 'package:core/core.dart';

import '../domain/qr_decoder.dart';
import 'image_picker_service.dart';

/// Picks an image and decodes a QR code from it. Returns null if the user
/// cancels the picker, otherwise the decoded payload or a [Failure].
class QrScanner {
  const QrScanner({required this.picker, required this.decoder});

  final ImagePickerService picker;
  final QrDecoder decoder;

  Future<Result<String, Failure>?> scanFromGallery() =>
      _scan(fromCamera: false);

  Future<Result<String, Failure>?> scanFromCamera() => _scan(fromCamera: true);

  Future<Result<String, Failure>?> _scan({required bool fromCamera}) async {
    try {
      final bytes = await picker.pickImageBytes(fromCamera: fromCamera);
      if (bytes == null) return null; // cancelled
      return decoder.decode(bytes);
    } on Object catch (e) {
      return Err(
        CaptureFailure('Image capture is not available here.', cause: e),
      );
    }
  }
}
