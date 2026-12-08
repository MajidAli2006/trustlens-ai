import 'package:equatable/equatable.dart';

import 'invoice.dart';

/// A known supplier in the user's trusted directory, with the payment details
/// previously confirmed as genuine. This is the reference an incoming invoice is
/// checked against — the core of payment-redirection ("changed bank details")
/// detection.
///
/// In this MVP the directory is seeded in-memory; persistence and user-managed
/// entries are a documented follow-up.
class SupplierRecord extends Equatable {
  const SupplierRecord({
    required this.id,
    required this.name,
    this.emailDomains = const [],
    this.bankDetails = const BankDetails(),
    this.note,
  });

  final String id;
  final String name;

  /// Email domains known to belong to this supplier, e.g. `northwind.co.uk`.
  final List<String> emailDomains;

  /// The bank details previously confirmed for this supplier.
  final BankDetails bankDetails;

  final String? note;

  /// Case-insensitive, punctuation-tolerant name match. Compares the significant
  /// words so "Northwind Supplies Ltd" matches "northwind supplies".
  bool matchesName(String? candidate) {
    if (candidate == null) return false;
    final a = _normalise(name);
    final b = _normalise(candidate);
    if (a.isEmpty || b.isEmpty) return false;
    return a == b || a.contains(b) || b.contains(a);
  }

  bool matchesEmailDomain(String? domain) {
    if (domain == null) return false;
    final d = domain.toLowerCase();
    return emailDomains.any((e) => e.toLowerCase() == d);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email_domains': emailDomains,
    'bank_details': bankDetails.toJson(),
    if (note != null) 'note': note,
  };

  factory SupplierRecord.fromJson(Map<String, dynamic> json) => SupplierRecord(
    id: json['id'] as String,
    name: json['name'] as String,
    emailDomains: (json['email_domains'] as List<dynamic>? ?? [])
        .map((e) => e as String)
        .toList(),
    bankDetails: json['bank_details'] == null
        ? const BankDetails()
        : BankDetails.fromJson(json['bank_details'] as Map<String, dynamic>),
    note: json['note'] as String?,
  );

  static String _normalise(String value) {
    final lower = value.toLowerCase();
    final stripped = lower.replaceAll(
      RegExp(r'\b(ltd|limited|llc|inc|plc|co|company|gmbh)\b\.?'),
      '',
    );
    return stripped
        .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  @override
  List<Object?> get props => [id, name, emailDomains, bankDetails, note];
}
