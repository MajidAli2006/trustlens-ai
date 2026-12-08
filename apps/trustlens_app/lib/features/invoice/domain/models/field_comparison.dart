import 'package:equatable/equatable.dart';

/// The outcome of comparing one invoice field against the supplier on file.
enum ComparisonStatus {
  /// Present on both and identical.
  match('Matches file'),

  /// Present on both but different — the critical signal for bank fields.
  changed('Changed'),

  /// On the invoice but absent from the supplier record.
  newOnInvoice('Not on file'),

  /// On file but absent from the invoice.
  missingOnInvoice('Missing');

  const ComparisonStatus(this.label);
  final String label;
}

/// A single row in the "on file vs on this invoice" comparison. The key guard
/// surfaces when a bank field's status is [ComparisonStatus.changed].
class FieldComparison extends Equatable {
  const FieldComparison({
    required this.label,
    required this.onFile,
    required this.onInvoice,
    required this.status,
    this.isBankField = false,
  });

  final String label;
  final String? onFile;
  final String? onInvoice;
  final ComparisonStatus status;

  /// Whether this field is part of payment details (IBAN / account / sort code).
  /// A change here is far more serious than, say, a changed address.
  final bool isBankField;

  /// A changed bank field is a common sign of payment-redirection fraud.
  bool get isCriticalChange =>
      isBankField && status == ComparisonStatus.changed;

  Map<String, dynamic> toJson() => {
    'label': label,
    'on_file': onFile,
    'on_invoice': onInvoice,
    'status': status.name,
    'is_bank_field': isBankField,
  };

  factory FieldComparison.fromJson(Map<String, dynamic> json) =>
      FieldComparison(
        label: json['label'] as String,
        onFile: json['on_file'] as String?,
        onInvoice: json['on_invoice'] as String?,
        status: ComparisonStatus.values.byName(json['status'] as String),
        isBankField: json['is_bank_field'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [label, onFile, onInvoice, status, isBankField];
}
