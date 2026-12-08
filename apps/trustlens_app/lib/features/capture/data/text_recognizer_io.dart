import 'dart:io';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;

import '../domain/text_recognizer.dart';
import 'unsupported_text_recognizer.dart';

/// ML Kit ships on-device text-recognition engines for Android and iOS only;
/// other io platforms (macOS, Windows, Linux) have no engine.
final bool textRecognitionSupported = Platform.isAndroid || Platform.isIOS;

TextRecognizer createTextRecognizer() => textRecognitionSupported
    ? const MlKitTextRecognizer()
    : const UnsupportedTextRecognizer();

/// On-device OCR via Google ML Kit. Runs on the device; no network.
class MlKitTextRecognizer implements TextRecognizer {
  const MlKitTextRecognizer();

  @override
  Future<Result<String, Failure>> recognize(Uint8List imageBytes) async {
    // The native recogniser is created per call and released in `finally`, so
    // no native handle outlives the scan.
    final recognizer = mlkit.TextRecognizer();
    Directory? temp;
    try {
      // ML Kit reads from a file path: write the bytes to a temp file,
      // recognise, then clean up in `finally`.
      temp = await Directory.systemTemp.createTemp('trustlens_ocr');
      final file = File('${temp.path}/capture');
      await file.writeAsBytes(imageBytes, flush: true);

      final result = await recognizer.processImage(
        mlkit.InputImage.fromFilePath(file.path),
      );

      final text = result.text.trim();
      if (text.isEmpty) {
        return const Err(
          CaptureFailure('No readable text was found in that image.'),
        );
      }
      return Ok(text);
    } on Object catch (e) {
      return Err(
        CaptureFailure('That image could not be read for text.', cause: e),
      );
    } finally {
      await recognizer.close();
      if (temp != null) {
        try {
          await temp.delete(recursive: true);
        } on Object {
          // A failed cleanup must not fail the scan.
        }
      }
    }
  }
}
