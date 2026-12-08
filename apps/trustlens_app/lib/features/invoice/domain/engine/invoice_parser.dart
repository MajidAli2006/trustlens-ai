import '../models/invoice.dart';

/// Deterministic, offline extraction of structured fields from pasted invoice
/// text. Conservative: a field that cannot be read with confidence is left null
/// rather than guessed. Performs no network access and treats the input as data.
///
/// Rule-based (regex) rather than model-driven, so the behaviour is transparent
/// and testable; an OCR or model extractor can be layered on later and
/// attributed via `DetectionSource.ocr` / `llmReasoning`.
abstract final class InvoiceParser {
  // Requires a digit right after the prefix so the literal word "invoice" is
  // not mistaken for a number (INV-20418 matches; "INVOICE" does not).
  static final _invoiceNumberPrefixed = RegExp(
    r'\bINV-?\d[A-Z0-9-]*\b',
    caseSensitive: false,
  );
  static final _invoiceNumberLabelled = RegExp(
    r'invoice\s*(?:number|no\.?|#|ref(?:erence)?)\s*[:#-]?\s*([A-Z0-9][A-Z0-9-]{2,})',
    caseSensitive: false,
  );
  static final _amount = RegExp(r'([£$€])\s?([0-9][0-9,]*(?:\.[0-9]{1,2})?)');
  static final _sortCode = RegExp(r'\b(\d{2}-\d{2}-\d{2})\b');
  static final _accountNumber = RegExp(
    r'\bacc(?:ount)?\.?\s*(?:number|no\.?|#)?\s*[:#-]?\s*(\d{7,9})\b',
    caseSensitive: false,
  );
  static final _iban = RegExp(r'\b([A-Za-z]{2}\d{2}[A-Za-z0-9]{10,30})\b');
  static final _email = RegExp(
    r'\b([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})\b',
  );
  static final _supplierLabelled = RegExp(
    r'(?:^|\n)\s*(?:from|supplier|vendor|company)\s*[:\-]\s*(.+)',
    caseSensitive: false,
  );
  static final _supplierSuffix = RegExp(
    r"\b([A-Z][A-Za-z&.,' -]{1,60}?\s(?:Ltd|Limited|LLC|Inc|PLC|GmbH|Co))\b",
  );

  static Invoice parse(String text) {
    return Invoice(
      rawText: text,
      supplierName: _supplierName(text),
      invoiceNumber: _invoiceNumber(text),
      amount: _amountValue(text),
      currencySymbol: _currency(text),
      amountText: _amountText(text),
      contactEmail: _firstGroup(_email, text),
      bankDetails: BankDetails(
        iban: _firstGroup(_iban, text)?.toUpperCase(),
        accountNumber: _firstGroup(_accountNumber, text),
        sortCode: _firstGroup(_sortCode, text),
      ),
    );
  }

  static String? _invoiceNumber(String text) {
    final prefixed = _invoiceNumberPrefixed.firstMatch(text);
    if (prefixed != null) return prefixed.group(0)!.toUpperCase();
    final labelled = _invoiceNumberLabelled.firstMatch(text);
    return labelled?.group(1)?.toUpperCase();
  }

  static String? _currency(String text) => _amount.firstMatch(text)?.group(1);

  static String? _amountText(String text) {
    final m = _amount.firstMatch(text);
    return m == null ? null : '${m.group(1)}${m.group(2)}';
  }

  static double? _amountValue(String text) {
    final raw = _amount.firstMatch(text)?.group(2);
    if (raw == null) return null;
    return double.tryParse(raw.replaceAll(',', ''));
  }

  static String? _supplierName(String text) {
    // Prefer a company-suffixed name (…Ltd / …Co), which is unambiguous.
    final suffix = _supplierSuffix.firstMatch(text)?.group(1);
    if (suffix != null) return _tidy(suffix);
    // Otherwise a "From:/Supplier:" line, but never an email address.
    final labelled = _supplierLabelled.firstMatch(text)?.group(1);
    if (labelled != null &&
        !labelled.contains('@') &&
        labelled.trim().isNotEmpty) {
      return _tidy(labelled);
    }
    return null;
  }

  static String _tidy(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String? _firstGroup(RegExp pattern, String text) {
    final m = pattern.firstMatch(text);
    if (m == null) return null;
    return (m.groupCount >= 1 ? m.group(1) : m.group(0))?.trim();
  }
}
