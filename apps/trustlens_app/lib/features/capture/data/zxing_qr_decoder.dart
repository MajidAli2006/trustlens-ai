import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:image/image.dart' as img;
// Hide zxing2's own `Result` so it does not clash with core's `Result`.
import 'package:zxing2/qrcode.dart' hide Result;

import '../domain/qr_decoder.dart';

/// A [QrDecoder] built on `image` (decoding) and `zxing2` (reading). Pure Dart,
/// so it works on every platform including web, with no camera or platform
/// channel.
class ZxingQrDecoder implements QrDecoder {
  const ZxingQrDecoder();

  @override
  Future<Result<String, Failure>> decode(Uint8List imageBytes) async {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      return const Err(CaptureFailure('That image could not be read.'));
    }

    final source = _luminanceSource(decoded);
    final bitmap = BinaryBitmap(HybridBinarizer(source));
    final hints = DecodeHints()..put(DecodeHintType.tryHarder);

    try {
      final result = QRCodeReader().decode(bitmap, hints: hints);
      final text = result.text.trim();
      if (text.isEmpty) {
        return const Err(CaptureFailure('No QR code was found in that image.'));
      }
      return Ok(text);
    } on Exception {
      return const Err(CaptureFailure('No QR code was found in that image.'));
    }
  }

  /// Packs the image's pixels into the ARGB `Int32List` zxing2 expects.
  static RGBLuminanceSource _luminanceSource(img.Image image) {
    final width = image.width;
    final height = image.height;
    final pixels = Int32List(width * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final p = image.getPixel(x, y);
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();
        pixels[y * width + x] = (0xFF << 24) | (r << 16) | (g << 8) | b;
      }
    }
    return RGBLuminanceSource(width, height, pixels);
  }
}
