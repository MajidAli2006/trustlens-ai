import 'dart:async';

import 'package:core/core.dart';

import '../domain/engine/invoice_parser.dart';
import '../domain/engine/invoice_verifier.dart';
import '../domain/models/invoice_verification_result.dart';
import '../domain/repositories/invoice_repository.dart';
import '../domain/repositories/supplier_repository.dart';

/// In-memory [InvoiceRepository]: parses and verifies invoices with the real
/// engine and emits its history on every change. It stays persistence-agnostic;
/// the composition root seeds it from, and writes changes back to, an
/// `InvoiceHistoryStore`, so history survives a restart.
class InMemoryInvoiceRepository implements InvoiceRepository {
  InMemoryInvoiceRepository({
    required InvoiceVerifier verifier,
    required SupplierRepository suppliers,
    List<InvoiceRecord> seed = const [],
  }) : _verifier = verifier,
       _suppliers = suppliers,
       _records = List.of(seed);

  final InvoiceVerifier _verifier;
  final SupplierRepository _suppliers;
  final List<InvoiceRecord> _records;
  final _controller = StreamController<List<InvoiceRecord>>.broadcast();

  static const _minLength = 10;

  @override
  List<InvoiceRecord> get history => List.unmodifiable(_records);

  @override
  Stream<List<InvoiceRecord>> watchHistory() => _controller.stream;

  @override
  InvoiceRecord? recordById(String id) {
    for (final r in _records) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<Result<InvoiceVerificationResult, Failure>> verify(
    String rawText, {
    String? supplierId,
  }) async {
    if (rawText.trim().length < _minLength) {
      return const Err(
        ValidationFailure('Please paste the invoice text to verify.'),
      );
    }
    final pinned = supplierId != null ? _suppliers.byId(supplierId) : null;
    if (supplierId != null && pinned == null) {
      return const Err(
        ValidationFailure('That supplier is no longer in your directory.'),
      );
    }

    try {
      final invoice = InvoiceParser.parse(rawText);
      final matched =
          pinned ??
          _suppliers.match(
            name: invoice.supplierName,
            emailDomain: invoice.emailDomain,
          );

      final result = _verifier.verify(invoice, supplier: matched);
      _records.insert(0, InvoiceRecord(result: result, title: _title(result)));
      _controller.add(history);
      return Ok(result);
    } on Object catch (e) {
      // Catch Object, not Exception: a malformed field can surface as an Error
      // (e.g. a failed parse/cast), and no input should ever crash a verify.
      return Err(
        AnalysisFailure('The invoice could not be verified.', cause: e),
      );
    }
  }

  @override
  void clear() {
    _records.clear();
    _controller.add(history);
  }

  void dispose() => _controller.close();

  static String _title(InvoiceVerificationResult r) {
    final parts = <String>[];
    if (r.invoice.invoiceNumber != null) parts.add(r.invoice.invoiceNumber!);
    final who = r.matchedSupplier?.name ?? r.invoice.supplierName;
    if (who != null) parts.add(who);
    if (parts.isEmpty && r.invoice.amountText != null) {
      parts.add(r.invoice.amountText!);
    }
    return parts.isEmpty ? 'Invoice check' : parts.join(' · ');
  }
}
