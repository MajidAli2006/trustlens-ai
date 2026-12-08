import 'package:equatable/equatable.dart';

import 'analysis_result.dart';
import 'scan_input.dart';

/// A persisted scan: the submitted input paired with its assessment, plus a
/// short display title. The [isDemo] flag lets the UI clearly label synthetic
/// demonstration data.
class AnalysisRecord extends Equatable {
  const AnalysisRecord({
    required this.input,
    required this.result,
    required this.title,
    this.isDemo = false,
  });

  final ScanInput input;
  final AnalysisResult result;
  final String title;
  final bool isDemo;

  String get id => result.analysisId;

  /// Serialises the whole record for local persistence. [AnalysisResult.toJson]
  /// deliberately omits the analysed text (it is not part of the API contract),
  /// so it is stored alongside here to keep the evidence inspector working after
  /// a reload.
  Map<String, dynamic> toJson() => {
    'input': input.toJson(),
    'result': result.toJson(),
    if (result.analysedText != null) 'analysed_text': result.analysedText,
    'title': title,
    'is_demo': isDemo,
  };

  factory AnalysisRecord.fromJson(Map<String, dynamic> json) => AnalysisRecord(
    input: ScanInput.fromJson(json['input'] as Map<String, dynamic>),
    result: AnalysisResult.fromJson(
      json['result'] as Map<String, dynamic>,
    ).copyWith(analysedText: json['analysed_text'] as String?),
    title: json['title'] as String,
    isDemo: json['is_demo'] as bool? ?? false,
  );

  @override
  List<Object?> get props => [input, result, title, isDemo];
}
