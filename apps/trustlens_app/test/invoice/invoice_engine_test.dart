import 'package:detection/detection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/invoice/data/in_memory_supplier_repository.dart';
import 'package:trustlens_app/features/invoice/demo/invoice_demos.dart';
import 'package:trustlens_app/features/invoice/domain/engine/invoice_parser.dart';
import 'package:trustlens_app/features/invoice/domain/engine/invoice_verifier.dart';

void main() {
  final suppliers = InMemorySupplierRepository(
    suppliers: InvoiceDemos.suppliers,
  );
  final verifier = InvoiceVerifier();

  group('InvoiceParser', () {
    test('extracts fields from the changed-bank-details invoice', () {
      final inv = InvoiceParser.parse(InvoiceDemos.changedBankDetails.rawText);
      expect(inv.invoiceNumber, 'INV-20418');
      expect(inv.amount, 4250.0);
      expect(inv.currencySymbol, '£');
      expect(inv.bankDetails.sortCode, '20-00-00');
      expect(inv.bankDetails.accountNumber, '55512345');
      expect(inv.emailDomain, 'northwind-supplies.co.uk');
      expect(inv.supplierName, contains('Northwind'));
    });

    test('extracts matching invoice bank details', () {
      final inv = InvoiceParser.parse(InvoiceDemos.matchingInvoice.rawText);
      expect(inv.bankDetails.accountNumber, '55779911');
      expect(inv.bankDetails.sortCode, '09-01-28');
      expect(inv.amount, 980.0);
    });
  });

  group('InvoiceVerifier', () {
    test('flags changed bank details as critical (payment redirection)', () {
      final inv = InvoiceParser.parse(InvoiceDemos.changedBankDetails.rawText);
      final supplier = suppliers.match(
        name: inv.supplierName,
        emailDomain: inv.emailDomain,
      );
      expect(supplier, isNotNull, reason: 'should match Northwind on file');

      final result = verifier.verify(inv, supplier: supplier);

      expect(result.riskLevel, RiskLevel.critical);
      expect(result.hasBankDetailChange, isTrue);
      expect(
        result.findings.any((f) => f.code == 'BANK_DETAILS_CHANGED'),
        isTrue,
      );
      expect(result.findings.first.category, ScamCategory.paymentRedirection);
    });

    test('a matching invoice is low risk with no bank change', () {
      final inv = InvoiceParser.parse(InvoiceDemos.matchingInvoice.rawText);
      final supplier = suppliers.match(
        name: inv.supplierName,
        emailDomain: inv.emailDomain,
      );
      final result = verifier.verify(inv, supplier: supplier);

      expect(result.hasBankDetailChange, isFalse);
      expect(result.riskLevel, RiskLevel.low);
      expect(result.findings, isEmpty);
      // The account and sort code rows should both read as matching.
      expect(
        result.comparisons
            .where((c) => c.isBankField)
            .every((c) => c.status.name == 'match'),
        isTrue,
      );
    });

    test('an unmatched supplier is flagged for independent verification', () {
      final inv = InvoiceParser.parse(InvoiceDemos.unknownSupplier.rawText);
      final supplier = suppliers.match(
        name: inv.supplierName,
        emailDomain: inv.emailDomain,
      );
      expect(supplier, isNull);

      final result = verifier.verify(inv, supplier: null);

      expect(result.findings.any((f) => f.code == 'UNKNOWN_SUPPLIER'), isTrue);
      expect(result.comparisons, isEmpty);
      // Urgency wording should also be picked up by the shared rules.
      expect(result.findings.any((f) => f.code == 'URGENCY'), isTrue);
    });

    test('result serialises to JSON', () {
      final inv = InvoiceParser.parse(InvoiceDemos.changedBankDetails.rawText);
      final supplier = suppliers.match(emailDomain: inv.emailDomain);
      final json = verifier.verify(inv, supplier: supplier).toJson();
      expect(json['risk_level'], 'critical');
      expect(json['comparisons'], isNotEmpty);
    });
  });
}
