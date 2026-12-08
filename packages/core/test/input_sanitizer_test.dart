import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InputSanitizer.defangUrl', () {
    test('renders links inert', () {
      expect(
        InputSanitizer.defangUrl('https://evil.example.com/login'),
        'hxxps://evil[.]example[.]com/login',
      );
      expect(
        InputSanitizer.defangUrl('http://bank.co.uk'),
        'hxxp://bank[.]co[.]uk',
      );
    });
  });

  group('InputSanitizer.redactForLogging', () {
    test('masks long number sequences keeping the last four', () {
      final out = InputSanitizer.redactForLogging(
        'card 4111 1111 1111 1234 end',
      );
      expect(out, contains('1234'));
      expect(out, isNot(contains('4111 1111 1111 1234')));
    });

    test('masks the local part of email addresses', () {
      final out = InputSanitizer.redactForLogging(
        'contact me at jane.doe@mail.com',
      );
      expect(out, contains('@mail.com'));
      expect(out, isNot(contains('jane.doe@mail.com')));
    });
  });

  group('InputSanitizer.normalizeWhitespace', () {
    test('collapses runs of whitespace and trims', () {
      expect(InputSanitizer.normalizeWhitespace('  a   b\n\tc '), 'a b c');
    });
  });
}
