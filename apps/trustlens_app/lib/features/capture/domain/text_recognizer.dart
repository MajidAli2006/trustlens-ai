import 'dart:typed_data';

import 'package:core/core.dart';

/// Extracts text from an image (OCR). An interface so the app does not depend
/// on a specific engine and the recogniser can be faked in tests. The result is
/// untrusted data: it goes back to the scanner for review, not acted on.
abstract interface class TextRecognizer {
  /// The recognised text, or a [Failure] if the image cannot be read, holds no
  /// text, or the platform has no on-device engine.
  Future<Result<String, Failure>> recognize(Uint8List imageBytes);
}
