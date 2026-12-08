/// Resolves the platform [TextRecognizer] at compile time. The web build gets
/// the stub, which imports neither `dart:io` nor ML Kit, so the mobile OCR
/// engine cannot break `flutter build web`; io platforms get the ML Kit
/// implementation. Both expose `textRecognitionSupported` and
/// `createTextRecognizer()`.
library;

export 'text_recognizer_stub.dart'
    if (dart.library.io) 'text_recognizer_io.dart';
