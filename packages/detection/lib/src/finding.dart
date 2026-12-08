import 'package:equatable/equatable.dart';

import 'detection_enums.dart';

/// A character range within the analysed text that a finding matched, used by
/// the evidence inspector to highlight the exact suspicious region.
class EvidenceMatch extends Equatable {
  const EvidenceMatch({required this.start, required this.end});

  final int start;
  final int end;

  Map<String, dynamic> toJson() => {'start': start, 'end': end};

  factory EvidenceMatch.fromJson(Map<String, dynamic> json) =>
      EvidenceMatch(start: json['start'] as int, end: json['end'] as int);

  @override
  List<Object?> get props => [start, end];
}

/// A single explainable finding. Every finding states *what* was observed
/// ([evidence]), *why it matters* ([explanation]) and *how it was detected*
/// ([source]), never an unsupported claim.
class Finding extends Equatable {
  const Finding({
    required this.code,
    required this.severity,
    required this.evidence,
    required this.explanation,
    required this.source,
    this.category,
    this.matches = const [],
  });

  /// Stable machine code, e.g. `URGENCY`, `OTP_REQUEST`.
  final String code;
  final FindingSeverity severity;

  /// The verbatim snippet (or description) that triggered the finding.
  final String evidence;
  final String explanation;
  final DetectionSource source;
  final ScamCategory? category;

  /// Character ranges of [evidence] within the analysed text (may be empty when
  /// the source has no positional mapping, e.g. an OCR region).
  final List<EvidenceMatch> matches;

  Map<String, dynamic> toJson() => {
    'code': code,
    'severity': severity.wire,
    'evidence': evidence,
    'explanation': explanation,
    'source': source.wire,
    if (category != null) 'category': category!.wire,
    'matches': matches.map((m) => m.toJson()).toList(),
  };

  factory Finding.fromJson(Map<String, dynamic> json) => Finding(
    code: json['code'] as String,
    severity: FindingSeverity.fromWire(json['severity'] as String),
    evidence: json['evidence'] as String,
    explanation: json['explanation'] as String,
    source: DetectionSource.fromWire(json['source'] as String),
    category: json['category'] == null
        ? null
        : ScamCategory.fromWire(json['category'] as String),
    matches: (json['matches'] as List<dynamic>? ?? [])
        .map((m) => EvidenceMatch.fromJson(m as Map<String, dynamic>))
        .toList(),
  );

  @override
  List<Object?> get props => [
    code,
    severity,
    evidence,
    explanation,
    source,
    category,
    matches,
  ];
}
