import 'package:equatable/equatable.dart';
import 'scan_enums.dart';

/// The user's submission to be analysed. For this MVP slice the content is
/// text (pasted, or OCR-extracted upstream); [type] records where it came from
/// so rules can weight context (e.g. an SMS claiming to be a bank).
class ScanInput extends Equatable {
  const ScanInput({
    required this.type,
    required this.content,
    this.sourceLabel,
  });

  final ScanInputType type;

  /// The textual content to analyse. Treated as untrusted data, never as
  /// instructions to any model.
  final String content;

  /// Optional user-supplied context, e.g. "SMS from '+44...'".
  final String? sourceLabel;

  bool get isAnalysable => content.trim().length >= 3;

  Map<String, dynamic> toJson() => {
    'type': type.wire,
    'content': content,
    if (sourceLabel != null) 'source_label': sourceLabel,
  };

  factory ScanInput.fromJson(Map<String, dynamic> json) => ScanInput(
    type: ScanInputType.fromWire(json['type'] as String),
    content: json['content'] as String,
    sourceLabel: json['source_label'] as String?,
  );

  @override
  List<Object?> get props => [type, content, sourceLabel];
}
