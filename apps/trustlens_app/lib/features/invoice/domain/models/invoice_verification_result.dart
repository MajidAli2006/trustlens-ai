import 'package:detection/detection.dart';
import 'package:equatable/equatable.dart';

import 'field_comparison.dart';
import 'invoice.dart';
import 'supplier_record.dart';

/// The explainable outcome of verifying an invoice. It reuses the shared
/// fraud-risk vocabulary ([RiskLevel], [Finding], [VerificationStep]) so the
/// result reads consistently with the scam scanner, and adds the structured
/// supplier comparison that is unique to invoices.
class InvoiceVerificationResult extends Equatable {
  const InvoiceVerificationResult({
    required this.id,
    required this.status,
    required this.riskLevel,
    required this.scoreVersion,
    required this.summary,
    required this.invoice,
    required this.createdAt,
    this.riskIndex,
    this.matchedSupplier,
    this.comparisons = const [],
    this.findings = const [],
    this.verificationSteps = const [],
    this.limitations = const [],
  });

  final String id;
  final AnalysisStatus status;
  final RiskLevel riskLevel;

  /// Transparent 0–100 rules index (null when inconclusive). Not a probability.
  final int? riskIndex;
  final String scoreVersion;
  final String summary;

  final Invoice invoice;

  /// The supplier the invoice was matched to, if any.
  final SupplierRecord? matchedSupplier;

  /// Field-by-field comparison against [matchedSupplier] (empty when unmatched).
  final List<FieldComparison> comparisons;

  final List<Finding> findings;
  final List<VerificationStep> verificationSteps;
  final List<String> limitations;
  final DateTime createdAt;

  /// Whether any bank field changed versus the supplier on file — the single
  /// most important signal this screen exists to surface.
  bool get hasBankDetailChange => comparisons.any((c) => c.isCriticalChange);

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status.wire,
    'risk_level': riskLevel.wire,
    'risk_index': riskIndex,
    'score_version': scoreVersion,
    'summary': summary,
    'invoice': invoice.toJson(),
    if (matchedSupplier != null) 'matched_supplier': matchedSupplier!.toJson(),
    'comparisons': comparisons.map((c) => c.toJson()).toList(),
    'findings': findings.map((f) => f.toJson()).toList(),
    'verification_steps': verificationSteps.map((v) => v.toJson()).toList(),
    'limitations': limitations,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  factory InvoiceVerificationResult.fromJson(Map<String, dynamic> json) =>
      InvoiceVerificationResult(
        id: json['id'] as String,
        status: AnalysisStatus.fromWire(json['status'] as String),
        riskLevel: RiskLevel.fromWire(json['risk_level'] as String),
        riskIndex: json['risk_index'] as int?,
        scoreVersion: json['score_version'] as String,
        summary: json['summary'] as String,
        invoice: Invoice.fromJson(json['invoice'] as Map<String, dynamic>),
        matchedSupplier: json['matched_supplier'] == null
            ? null
            : SupplierRecord.fromJson(
                json['matched_supplier'] as Map<String, dynamic>,
              ),
        comparisons: (json['comparisons'] as List<dynamic>? ?? [])
            .map((c) => FieldComparison.fromJson(c as Map<String, dynamic>))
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
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  @override
  List<Object?> get props => [
    id,
    status,
    riskLevel,
    riskIndex,
    scoreVersion,
    summary,
    invoice,
    matchedSupplier,
    comparisons,
    findings,
    verificationSteps,
    limitations,
    createdAt,
  ];
}
