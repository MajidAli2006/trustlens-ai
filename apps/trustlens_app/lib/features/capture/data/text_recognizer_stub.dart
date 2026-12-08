import '../domain/text_recognizer.dart';
import 'unsupported_text_recognizer.dart';

/// No on-device OCR engine on this platform (web and any non-io target).
const bool textRecognitionSupported = false;

/// The UI checks [textRecognitionSupported] and hides the affordance when it is
/// false, so this recogniser is only reached as a fallback.
TextRecognizer createTextRecognizer() => const UnsupportedTextRecognizer();
