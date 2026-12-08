import 'package:equatable/equatable.dart';

/// A set of bank payment details. Any of the fields may be absent depending on
/// what an invoice (or supplier record) provides. All values are treated as
/// untrusted data — never acted upon, only compared and displayed.
class BankDetails extends Equatable {
  const BankDetails({this.iban, this.accountNumber, this.sortCode});

  final String? iban;
  final String? accountNumber;
  final String? sortCode;

  bool get hasAny => iban != null || accountNumber != null || sortCode != null;

  Map<String, dynamic> toJson() => {
    if (iban != null) 'iban': iban,
    if (accountNumber != null) 'account_number': accountNumber,
    if (sortCode != null) 'sort_code': sortCode,
  };

  factory BankDetails.fromJson(Map<String, dynamic> json) => BankDetails(
    iban: json['iban'] as String?,
    accountNumber: json['account_number'] as String?,
    sortCode: json['sort_code'] as String?,
  );

  @override
  List<Object?> get props => [iban, accountNumber, sortCode];
}

/// A structured invoice extracted from pasted text (or OCR). Fields are
/// optional: an invoice that omits a value leaves it null rather than guessing.
/// [rawText] is retained so the free-text fraud rules can run on the original
/// wording and so evidence can be shown.
class Invoice extends Equatable {
  const Invoice({
    required this.rawText,
    this.supplierName,
    this.invoiceNumber,
    this.amount,
    this.currencySymbol,
    this.amountText,
    this.contactEmail,
    this.bankDetails = const BankDetails(),
  });

  final String rawText;
  final String? supplierName;
  final String? invoiceNumber;

  /// Parsed numeric amount, if one could be read.
  final double? amount;

  /// The currency symbol as it appeared (e.g. `£`, `$`, `€`).
  final String? currencySymbol;

  /// The amount exactly as it appeared in the text, for display.
  final String? amountText;

  final String? contactEmail;
  final BankDetails bankDetails;

  /// The email domain (lower-cased) of [contactEmail], if present.
  String? get emailDomain {
    final email = contactEmail;
    if (email == null) return null;
    final at = email.lastIndexOf('@');
    if (at < 0 || at == email.length - 1) return null;
    return email.substring(at + 1).toLowerCase();
  }

  Map<String, dynamic> toJson() => {
    'raw_text': rawText,
    if (supplierName != null) 'supplier_name': supplierName,
    if (invoiceNumber != null) 'invoice_number': invoiceNumber,
    if (amount != null) 'amount': amount,
    if (currencySymbol != null) 'currency_symbol': currencySymbol,
    if (amountText != null) 'amount_text': amountText,
    if (contactEmail != null) 'contact_email': contactEmail,
    'bank_details': bankDetails.toJson(),
  };

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
    rawText: json['raw_text'] as String,
    supplierName: json['supplier_name'] as String?,
    invoiceNumber: json['invoice_number'] as String?,
    amount: (json['amount'] as num?)?.toDouble(),
    currencySymbol: json['currency_symbol'] as String?,
    amountText: json['amount_text'] as String?,
    contactEmail: json['contact_email'] as String?,
    bankDetails: json['bank_details'] == null
        ? const BankDetails()
        : BankDetails.fromJson(json['bank_details'] as Map<String, dynamic>),
  );

  @override
  List<Object?> get props => [
    rawText,
    supplierName,
    invoiceNumber,
    amount,
    currencySymbol,
    amountText,
    contactEmail,
    bankDetails,
  ];
}
