/// Utilities for rendering untrusted content safely and for redacting sensitive
/// values before they are logged or sent to an external processor.
///
/// These are deliberately simple, deterministic transformations. They are a
/// defence-in-depth aid, not a guarantee: callers must still treat all
/// extracted content as untrusted.
abstract final class InputSanitizer {
  static final _schemeRe = RegExp(r'https?://', caseSensitive: false);
  static final _dotRe = RegExp(r'\.');
  // 12–19 digit runs (payment card / long account numbers), allowing spaces or
  // dashes as separators.
  static final _longNumberRe = RegExp(r'\b(?:\d[ -]?){12,19}\b');
  static final _emailRe = RegExp(
    r'([a-zA-Z0-9._%+-])[a-zA-Z0-9._%+-]*(@[a-zA-Z0-9.-]+)',
  );

  /// Renders a URL as inert, non-clickable "defanged" text so it cannot be
  /// accidentally opened or auto-linked by a rich-text widget.
  ///
  /// `https://evil.example.com/login` → `hxxps://evil[.]example[.]com/login`
  static String defangUrl(String url) {
    final withScheme = url.replaceAllMapped(
      _schemeRe,
      (m) => m[0]!.toLowerCase().replaceFirst('http', 'hxxp'),
    );
    return withScheme.replaceAll(_dotRe, '[.]');
  }

  /// Masks values that look sensitive (long number sequences, the local part of
  /// email addresses) so a string is safe to write to a log.
  ///
  /// This is intended for logging/telemetry, not for display of the user's own
  /// content back to them.
  static String redactForLogging(String input) {
    var out = input.replaceAllMapped(_longNumberRe, (m) {
      final digits = m[0]!.replaceAll(RegExp(r'[ -]'), '');
      final last4 = digits.length >= 4
          ? digits.substring(digits.length - 4)
          : '';
      return '•••• •••• •••• $last4'.trim();
    });
    out = out.replaceAllMapped(_emailRe, (m) => '${m[1]}•••${m[2]}');
    return out;
  }

  /// Collapses runs of whitespace and trims, giving a stable form for rule
  /// matching without altering meaningful token boundaries.
  static String normalizeWhitespace(String input) =>
      input.replaceAll(RegExp(r'\s+'), ' ').trim();
}
