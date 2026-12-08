import 'dart:typed_data';

import 'package:core/core.dart';

/// Decodes a QR code from image bytes. An interface so the app does not depend
/// on a specific library and the decoder can be faked in tests. The image is
/// treated as data; it is never fetched or followed.
abstract interface class QrDecoder {
  /// The decoded payload, or a [Failure] if the image cannot be read or holds
  /// no QR code.
  Future<Result<String, Failure>> decode(Uint8List imageBytes);
}
