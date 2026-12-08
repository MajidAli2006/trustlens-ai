import '../domain/engine/invoice_parser.dart';
import '../domain/engine/invoice_verifier.dart';
import '../domain/models/invoice.dart';
import '../domain/models/supplier_record.dart';
import '../domain/repositories/invoice_repository.dart';
import '../domain/repositories/supplier_repository.dart';

/// A synthetic invoice a client or recruiter can run instantly. The [rawText] is
/// crafted test data (never a real invoice) and is run through the real
/// [InvoiceVerifier], so the result is genuine rather than canned.
class InvoiceDemo {
  const InvoiceDemo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.rawText,
    required this.expectation,
  });

  final String id;
  final String title;
  final String subtitle;
  final String rawText;
  final String expectation;
}

/// Seeded trusted-supplier directory and demonstration invoices.
abstract final class InvoiceDemos {
  static const suppliers = <SupplierRecord>[
    SupplierRecord(
      id: 'sup_northwind',
      name: 'Northwind Supplies Ltd',
      emailDomains: ['northwind-supplies.co.uk'],
      bankDetails: BankDetails(
        iban: 'GB29NWBK60161331926819',
        accountNumber: '10029384',
        sortCode: '40-11-22',
      ),
      note: 'Office & stationery supplier. Details confirmed March 2025.',
    ),
    SupplierRecord(
      id: 'sup_riverside',
      name: 'Riverside Print Co',
      emailDomains: ['riversideprint.co.uk'],
      bankDetails: BankDetails(accountNumber: '55779911', sortCode: '09-01-28'),
      note: 'Printing & signage.',
    ),
    SupplierRecord(
      id: 'sup_meridian',
      name: 'Meridian IT Services Ltd',
      emailDomains: ['meridian-it.com'],
      bankDetails: BankDetails(
        iban: 'GB82WEST12345698765432',
        accountNumber: '70010544',
        sortCode: '20-00-00',
      ),
      note: 'Managed IT support.',
    ),
  ];

  static const changedBankDetails = InvoiceDemo(
    id: 'inv_changed_bank',
    title: 'Changed bank details',
    subtitle: 'A known supplier, but a new account and urgent wording',
    rawText:
        'From: accounts@northwind-supplies.co.uk\n'
        'Northwind Supplies Ltd\n\n'
        'Hi, please find attached invoice INV-20418 for £4,250 for the March '
        'order.\n\n'
        'Please note our bank details have changed — kindly use the new account '
        'for this payment:\n'
        'Sort code: 20-00-00\n'
        'Account number: 55512345\n\n'
        'Payment is due immediately to avoid disruption to your account. '
        'Thanks.',
    expectation:
        'Expected: critical — the account differs from Northwind on file '
        '(payment redirection) plus urgency.',
  );

  static const matchingInvoice = InvoiceDemo(
    id: 'inv_matching',
    title: 'A routine, matching invoice',
    subtitle: 'Details match the supplier on file; ordinary wording',
    rawText:
        'From: billing@riversideprint.co.uk\n'
        'Riverside Print Co\n\n'
        'Invoice INV-7781 for £980.00 — banners and flyers for the May event.\n'
        'Payable within 30 days to our usual account:\n'
        'Sort code 09-01-28, account number 55779911.\n'
        'Thank you for your business.',
    expectation:
        'Expected: low observed risk — payment details match Riverside '
        'Print Co on file.',
  );

  static const unknownSupplier = InvoiceDemo(
    id: 'inv_unknown',
    title: 'Unknown supplier, urgent',
    subtitle: 'Not in your directory, pressing for immediate payment',
    rawText:
        'From: finance@apex-trading-invoices.com\n'
        'Apex Trading Ltd\n\n'
        'Invoice INV-5540 for £7,900 is now overdue. Please act now and remit '
        'to the new account below as soon as possible:\n'
        'Sort code: 11-22-33\n'
        'Account: 44455566\n'
        'Failure to pay today may result in suspension of service.',
    expectation:
        'Expected: elevated risk — unmatched supplier with urgency and a '
        '"new account" request.',
  );

  static const all = <InvoiceDemo>[
    changedBankDetails,
    matchingInvoice,
    unknownSupplier,
  ];

  /// Runs every demonstration invoice through the *real* parser, supplier match
  /// and verifier, so the seeded history is genuine engine output rather than
  /// canned data. Each record is flagged [InvoiceRecord.isDemo] so the UI can
  /// label it clearly.
  static List<InvoiceRecord> seedRecords(
    InvoiceVerifier verifier,
    SupplierRepository suppliers,
  ) {
    final records = <InvoiceRecord>[];
    for (final demo in all) {
      final invoice = InvoiceParser.parse(demo.rawText);
      final supplier = suppliers.match(
        name: invoice.supplierName,
        emailDomain: invoice.emailDomain,
      );
      final result = verifier.verify(invoice, supplier: supplier);
      records.add(
        InvoiceRecord(result: result, title: demo.title, isDemo: true),
      );
    }
    return records;
  }
}
