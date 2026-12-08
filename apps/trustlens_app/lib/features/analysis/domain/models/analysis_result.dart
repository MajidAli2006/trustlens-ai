import 'package:detection/detection.dart';
import 'package:equatable/equatable.dart';

import 'provider_status.dart';

/// The structured, explainable output of the analysis pipeline. Mirrors the
/// JSON contract documented in docs/api-contracts.md and validated on the
/// backend with Pydantic.
class AnalysisResult extends Equatable {
  const AnalysisResult({
    required this.analysisId,
    required this.status,
    required this.riskLevel,
    required this.scoreVersion,
    required this.summary,
    required this.createdAt,
    this.riskIndex,
    this.suspectedCategories = const [],
    this.findings = const [],
    this.verificationSteps = const [],
    this.limitations = const [],
    this.providerStatus = const [],
    this.analysedText,
  });

  final String analysisId;
  final AnalysisStatus status;
  final RiskLevel riskLevel;

  /// Transparent 0–100 rules index. Null when inconclusive. Not a calibrated
  /// probability of fraud — see docs/risk-scoring.md.
  final int? riskIndex;

  /// Version of the scoring rules used, e.g. `rules-v1`.
  final String scoreVersion;
  final String summary;
  final List<ScamCategory> suspectedCategories;
  final List<Finding> findings;
  final List<VerificationStep> verificationSteps;
  final List<String> limitations;
  final List<ProviderStatus> providerStatus;
  final DateTime createdAt;

  /// The (sanitised) text the assessment was run on, retained so the evidence
  /// inspector can highlight matched regions. Not part of the wire contract by
  /// default.
  final String? analysedText;

  Map<String, dynamic> toJson() => {
    'analysis_id': analysisId,
    'status': status.wire,
    'risk_level': riskLevel.wire,
    'risk_index': riskIndex,
    'score_version': scoreVersion,
    'summary': summary,
    'suspected_categories': suspectedCategories.map((c) => c.wire).toList(),
    'findings': findings.map((f) => f.toJson()).toList(),
    'verification_steps': verificationSteps.map((v) => v.toJson()).toList(),
    'limitations': limitations,
    'provider_status': providerStatus.map((p) => p.toJson()).toList(),
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  factory AnalysisResult.fromJson(Map<String, dynamic> json) => AnalysisResult(
    analysisId: json['analysis_id'] as String,
    status: AnalysisStatus.fromWire(json['status'] as String),
    riskLevel: RiskLevel.fromWire(json['risk_level'] as String),
    riskIndex: json['risk_index'] as int?,
    scoreVersion: json['score_version'] as String,
    summary: json['summary'] as String,
    suspectedCategories: (json['suspected_categories'] as List<dynamic>? ?? [])
        .map((c) => ScamCategory.fromWire(c as String))
        .toList(),
    findings: (json['findings'] as List<dynamic>? ?? [])
        .map((f) => Finding.fromJson(f as Map<String, dynamic>))
        .toList(),
    verificationSteps: (json['verification_steps'] as List<dynamic>? ?? [])
        .map((v) => VerificationStep.fromJson(v as Map<String, dynamic>))
        .toList(),
    limitations: (json['limitations'] as List<dynamic>? ?? [])
        .map((e) => e as String)
        .toList(),
    providerStatus: (json['provider_status'] as List<dynamic>? ?? [])
        .map((p) => ProviderStatus.fromJson(p as Map<String, dynamic>))
        .toList(),
    createdAt: DateTime.parse(json['created_at'] as String),
    analysedText: json['analysed_text'] as String?,
  );

  /// Returns a copy with selected fields replaced. Used by remote providers to
  /// backfill [analysedText] from the submitted content when the server omits
  /// it, so the evidence inspector can still highlight matches.
  AnalysisResult copyWith({String? analysedText}) => AnalysisResult(
    analysisId: analysisId,
    status: status,
    riskLevel: riskLevel,
    scoreVersion: scoreVersion,
    summary: summary,
    createdAt: createdAt,
    riskIndex: riskIndex,
    suspectedCategories: suspectedCategories,
    findings: findings,
    verificationSteps: verificationSteps,
    limitations: limitations,
    providerStatus: providerStatus,
    analysedText: analysedText ?? this.analysedText,
  );

  @override
  List<Object?> get props => [
    analysisId,
    status,
    riskLevel,
    riskIndex,
    scoreVersion,
    summary,
    suspectedCategories,
    findings,
    verificationSteps,
    limitations,
    providerStatus,
    createdAt,
    analysedText,
  ];
}
