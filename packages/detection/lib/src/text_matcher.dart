import 'finding.dart';

/// Low-level helpers for locating evidence within analysed text. Shared by the
/// keyword rules and the URL analyzer so every finding can point back to the
/// exact characters that triggered it.
abstract final class TextMatcher {
  /// All non-overlapping matches of [pattern] in [text], as evidence ranges.
  static List<EvidenceMatch> ranges(String text, RegExp pattern) => pattern
      .allMatches(text)
      .map((m) => EvidenceMatch(start: m.start, end: m.end))
      .toList(growable: false);

  /// The substring at [match], trimmed, or empty if out of bounds.
  static String snippet(String text, EvidenceMatch match) {
    if (match.start < 0 ||
        match.end > text.length ||
        match.start >= match.end) {
      return '';
    }
    return text.substring(match.start, match.end).trim();
  }

  /// Builds a case-insensitive alternation RegExp from literal [phrases],
  /// escaping regex metacharacters and applying word boundaries where the
  /// phrase begins/ends with a word character.
  static RegExp anyOf(List<String> phrases) {
    final escaped = phrases.map((p) {
      final e = RegExp.escape(p);
      final startB = RegExp(r'^\w').hasMatch(p) ? r'\b' : '';
      final endB = RegExp(r'\w$').hasMatch(p) ? r'\b' : '';
      return '$startB$e$endB';
    });
    return RegExp('(?:${escaped.join('|')})', caseSensitive: false);
  }
}
