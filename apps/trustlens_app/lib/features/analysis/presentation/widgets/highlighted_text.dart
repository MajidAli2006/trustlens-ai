import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';
import 'package:flutter/material.dart';

/// Renders analysed text with the character ranges of [highlights] visually
/// emphasised in [tone], for the evidence inspector.
///
/// Emphasis is never colour-only: highlighted spans are also bold and
/// underlined, and the widget exposes a semantic description of what is marked.
class HighlightedText extends StatelessWidget {
  const HighlightedText({
    required this.text,
    required this.highlights,
    required this.tone,
    this.semanticsLabel,
    super.key,
  });

  final String text;
  final List<EvidenceMatch> highlights;
  final RiskTone tone;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    // Slightly loosened leading keeps long analysed passages readable in the
    // evidence inspector.
    final base = context.texts.bodyLarge!.copyWith(
      color: t.textPrimary,
      height: 1.6,
    );
    final fg = t.riskForeground(tone);
    final bg = t.riskBackground(tone);

    final ranges = _normalise(highlights, text.length);
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final r in ranges) {
      if (r.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, r.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(r.start, r.end),
          style: base.copyWith(
            color: fg,
            backgroundColor: bg,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
            decorationColor: fg,
          ),
        ),
      );
      cursor = r.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Semantics(
      label: semanticsLabel,
      child: SelectableText.rich(TextSpan(style: base, children: spans)),
    );
  }

  /// Clamps, sorts and merges overlapping ranges so span construction is safe.
  static List<EvidenceMatch> _normalise(List<EvidenceMatch> input, int length) {
    final valid =
        input
            .map(
              (m) => EvidenceMatch(
                start: m.start.clamp(0, length),
                end: m.end.clamp(0, length),
              ),
            )
            .where((m) => m.end > m.start)
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));

    final merged = <EvidenceMatch>[];
    for (final m in valid) {
      if (merged.isNotEmpty && m.start <= merged.last.end) {
        final last = merged.removeLast();
        merged.add(
          EvidenceMatch(
            start: last.start,
            end: m.end > last.end ? m.end : last.end,
          ),
        );
      } else {
        merged.add(m);
      }
    }
    return merged;
  }
}
