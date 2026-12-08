import 'dart:typed_data';

import 'package:core/core.dart';

import '../domain/text_recognizer.dart';

/// A [TextRecognizer] for platforms with no on-device engine (web, desktop). It
/// returns a [CaptureFailure] with a message. Free of `dart:io`, so it is safe
/// in the web build.
class UnsupportedTextRecognizer implements TextRecognizer {
  const UnsupportedTextRecognizer([this.message = _defaultMessage]);

  final String message;

  static const _defaultMessage =
      'Text recognition runs in the TrustLens mobile app. Here, paste the text '
      'you want to check instead.';

  @override
  Future<Result<String, Failure>> recognize(Uint8List imageBytes) async =>
      Err(CaptureFailure(message));
}
