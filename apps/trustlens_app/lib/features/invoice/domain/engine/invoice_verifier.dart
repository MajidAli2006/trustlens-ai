import 'dart:math';

import 'package:core/core.dart';
import 'package:detection/detection.dart';

import '../models/field_comparison.dart';
import '../models/invoice.dart';
import '../models/invoice_verification_result.dart';
import '../models/supplier_record.dart';

/// Deterministic, offline invoice verification.
///
/// It compares the invoice's payment details against the matched supplier on
/// file, raises structured findings (a changed bank detail is the critical
/// payment-redirection signal), runs the shared free-text fraud rules on the
/// invoice wording, and scores with the shared [RiskScorer]. No network access;
/// the invoice is treated purely as untrusted data.
class InvoiceVerifier {
  InvoiceVerifier({
    List<KeywordRule>? rules,
    Random? random,
    DateTime Function()? clock,
  }) : _rules = rules ?? KeywordRuleSet.rules,
       _random = random ?? Random.secure(),
       _clock = clock ?? DateTime.now;

  final List<KeywordRule> _rules;
  final Random _random;
  final DateTime Function() _clock;

  InvoiceVerificationResult verify(
    Invoice invoice, {
    SupplierRecord? supplier,
  }) {
    final id = uuidV4(random: _random);
    final now = _clock();

    final findings = <Finding>[];
    final comparisons = supplier == null
        ? const <FieldComparison>[]
        : _compare(invoice, supplier);

    final changedBankFields = comparisons
        .where((c) => c.isCriticalChange)
        .map((c) => c.label.toLowerCase())
        .toList();

    if (changedBankFields.isNotEmpty) {
      findings.add(
        Finding(
          code: 'BANK_DETAILS_CHANGED',
          severity: FindingSeverity.critical,
          evidence: _listPhrase(changedBankFields),
          explanation:
              'The payment details on this invoice differ from the ones on '
              'file for ${supplier!.name}. Changing bank details at the point '
              'of payment is the defining move of invoice-redirection fraud.',
          source: DetectionSource.heuristic,
          category: ScamCategory.paymentRedirection,
        ),
      );
    }

    if (supplier != null &&
        supplier.emailDomains.isNotEmpty &&
        invoice.emailDomain != null &&
        !supplier.matchesEmailDomain(invoice.emailDomain)) {
      findings.add(
        Finding(
          code: 'SENDER_DOMAIN_MISMATCH',
          severity: FindingSeverity.high,
          evidence: invoice.emailDomain!,
          explanation:
              'The sender\'s email domain does not match the address on file '
              'for ${supplier.name}. Look-alike domains are used to impersonate '
              'a genuine supplier.',
          source: DetectionSource.heuristic,
          category: ScamCategory.invoiceFraud,
        ),
      );
    }

    if (supplier == null) {
      findings.add(
        Finding(
          code: 'UNKNOWN_SUPPLIER',
          severity: FindingSeverity.medium,
          evidence: invoice.supplierName ?? 'unidentified supplier',
          explanation:
              'This invoice could not be matched to a supplier in your trusted '
              'directory, so its payment details cannot be checked against a '
              'known-good reference. Verify the supplier independently.',
          source: DetectionSource.heuristic,
          category: ScamCategory.invoiceFraud,
        ),
      );
    }

    // Shared free-text fraud rules on the original invoice wording (urgency,
    // "new account" language, unusual payment methods, etc.).
    for (final rule in _rules) {
      final f = rule.evaluate(invoice.rawText);
      if (f != null) findings.add(f);
    }

    final deduped = _dedupeByCode(findings)
      ..sort((a, b) => b.severity.weight.compareTo(a.severity.weight));

    final assessment = RiskScorer.score(deduped);
    final hasBankChange = changedBankFields.isNotEmpty;

    return InvoiceVerificationResult(
      id: id,
      status: AnalysisStatus.completed,
      riskLevel: assessment.level,
      riskIndex: assessment.index,
      scoreVersion: KeywordRuleSet.version,
      summary: _summary(
        level: assessment.level,
        count: deduped.length,
        supplier: supplier,
        hasBankChange: hasBankChange,
      ),
      invoice: invoice,
      matchedSupplier: supplier,
      comparisons: comparisons,
      findings: deduped,
      verificationSteps: _steps(deduped, comparisons: comparisons),
      limitations: _limitations(supplier: supplier),
      createdAt: now,
    );
  }

  List<FieldComparison> _compare(Invoice invoice, SupplierRecord supplier) {
    final rows = <FieldComparison>[];

    void bankRow(String label, String? onFile, String? onInvoice) {
      final status = _statusFor(onFile, onInvoice);
      if (status == null) return;
      rows.add(
        FieldComparison(
          label: label,
          onFile: onFile,
          onInvoice: onInvoice,
          status: status,
          isBankField: true,
        ),
      );
    }

    bankRow('IBAN', supplier.bankDetails.iban, invoice.bankDetails.iban);
    bankRow(
      'Account number',
      supplier.bankDetails.accountNumber,
      invoice.bankDetails.accountNumber,
    );
    bankRow(
      'Sort code',
      supplier.bankDetails.sortCode,
      invoice.bankDetails.sortCode,
    );

    final fileDomain = supplier.emailDomains.isEmpty
        ? null
        : supplier.emailDomains.first;
    final invoiceDomain = invoice.emailDomain;
    final emailStatus = _statusFor(fileDomain, invoiceDomain);
    if (emailStatus != null) {
      rows.add(
        FieldComparison(
          label: 'Sender domain',
          onFile: fileDomain,
          onInvoice: invoiceDomain,
          status: emailStatus,
          isBankField: false,
        ),
      );
    }
    return rows;
  }

  /// Compares two field values after normalising away spacing/punctuation/case.
  ComparisonStatus? _statusFor(String? onFile, String? onInvoice) {
    final nf = _normalise(onFile);
    final ni = _normalise(onInvoice);
    if (nf == null && ni == null) return null;
    if (nf != null && ni != null) {
      return nf == ni ? ComparisonStatus.match : ComparisonStatus.changed;
    }
    return nf == null
        ? ComparisonStatus.newOnInvoice
        : ComparisonStatus.missingOnInvoice;
  }

  static String? _normalise(String? value) {
    if (value == null) return null;
    final n = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return n.isEmpty ? null : n;
  }

  List<Finding> _dedupeByCode(List<Finding> findings) {
    final seen = <String>{};
    final out = <Finding>[];
    for (final f in findings) {
      if (seen.add(f.code)) out.add(f);
    }
    return out;
  }

  String _listPhrase(List<String> items) {
    if (items.length == 1) return items.first;
    if (items.length == 2) return '${items[0]} and ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
  }

  String _summary({
    required RiskLevel level,
    required int count,
    required SupplierRecord? supplier,
    required bool hasBankChange,
  }) {
    if (hasBankChange) {
      return 'The payment details on this invoice do not match '
          '${supplier!.name} on file. This is the classic payment-redirection '
          'pattern — confirm any change by phone before paying.';
    }
    if (supplier != null && count == 0) {
      return 'The payment details match ${supplier.name} on file and no fraud '
          'indicators were found. This is not a guarantee that the invoice is '
          'genuine.';
    }
    final plural = count == 1 ? 'indicator was' : 'indicators were';
    final base = '$count $plural identified on this invoice.';
    if (supplier == null) {
      return '$base The supplier could not be matched to your trusted '
          'directory.';
    }
    return base;
  }

  static const _confirmBankChange = VerificationStep(
    id: 'confirm_bank_change',
    description:
        'Call the supplier on a number you already hold (not one from this '
        'invoice or email) to confirm any change of bank details before paying.',
  );
  static const _matchPrevious = VerificationStep(
    id: 'match_previous_invoice',
    description:
        'Compare the account details against a previous, trusted invoice or '
        'your records for this supplier.',
  );
  static const _verifyExtraction = VerificationStep(
    id: 'verify_figures',
    description:
        'Check the amount, invoice number and account details against the '
        'original document — extracted fields are best-effort.',
  );

  List<VerificationStep> _steps(
    List<Finding> findings, {
    required List<FieldComparison> comparisons,
  }) {
    final steps = <String, VerificationStep>{};
    final hasBankChange = comparisons.any((c) => c.isCriticalChange);

    if (hasBankChange || findings.isNotEmpty) {
      steps[_confirmBankChange.id] = _confirmBankChange;
    }
    steps[_matchPrevious.id] = _matchPrevious;
    // Pull in the shared independent-verification steps relevant to the findings.
    for (final step in VerificationCatalog.build(findings)) {
      steps[step.id] = step;
    }
    steps[_verifyExtraction.id] = _verifyExtraction;
    return steps.values.toList(growable: false);
  }

  List<String> _limitations({required SupplierRecord? supplier}) {
    return [
      if (supplier == null)
        'The supplier was not matched to your directory, so no reference bank '
            'details were available to compare against.'
      else
        'Supplier details come from a seeded demo directory, not a verified '
            'registry.',
      'Field extraction is best-effort from text; always confirm figures '
          'against the original invoice.',
      'TrustLens cannot confirm an invoice is genuine — it highlights risk so '
          'you can verify independently.',
    ];
  }
}
