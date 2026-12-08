import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/activity/domain/activity_feed.dart';
import 'package:trustlens_app/features/activity/domain/activity_item.dart';
import 'package:trustlens_app/features/analysis/data/in_memory_analysis_repository.dart';
import 'package:trustlens_app/features/analysis/data/local_analysis_provider.dart';
import 'package:trustlens_app/features/analysis/domain/engine/analysis_engine.dart';
import 'package:trustlens_app/features/demo/demo_scenarios.dart';
import 'package:trustlens_app/features/invoice/data/in_memory_invoice_repository.dart';
import 'package:trustlens_app/features/invoice/data/in_memory_supplier_repository.dart';
import 'package:trustlens_app/features/invoice/demo/invoice_demos.dart';
import 'package:trustlens_app/features/invoice/domain/engine/invoice_verifier.dart';

void main() {
  late AnalysisEngine engine;
  late InvoiceVerifier verifier;
  late InMemorySupplierRepository suppliers;
  late InMemoryAnalysisRepository scans;
  late InMemoryInvoiceRepository invoices;
  late ActivityFeed feed;

  setUp(() {
    engine = AnalysisEngine();
    verifier = InvoiceVerifier();
    suppliers = InMemorySupplierRepository(suppliers: InvoiceDemos.suppliers);
    scans = InMemoryAnalysisRepository(
      provider: LocalAnalysisProvider(engine: engine),
      seed: DemoScenarios.seedRecords(engine),
    );
    invoices = InMemoryInvoiceRepository(
      verifier: verifier,
      suppliers: suppliers,
      seed: InvoiceDemos.seedRecords(verifier, suppliers),
    );
    feed = ActivityFeed(scans: scans, invoices: invoices);
  });

  tearDown(() async {
    await feed.dispose();
    scans.dispose();
    invoices.dispose();
  });

  test('merges both histories into one feed', () {
    expect(feed.items.length, scans.history.length + invoices.history.length);
    expect(scans.history, isNotEmpty);
    expect(invoices.history, isNotEmpty);
  });

  test('includes entries from both scans and invoices', () {
    expect(feed.items.any((i) => i.kind == ActivityKind.scan), isTrue);
    expect(feed.items.any((i) => i.kind == ActivityKind.invoice), isTrue);
  });

  test('is ordered most recent first', () {
    final items = feed.items;
    for (var i = 1; i < items.length; i++) {
      expect(
        items[i - 1].createdAt.isBefore(items[i].createdAt),
        isFalse,
        reason: 'feed must be sorted newest-first',
      );
    }
  });

  test('invoice entries route to the invoice detail page', () {
    final invoiceItem = feed.items.firstWhere(
      (i) => i.kind == ActivityKind.invoice,
    );
    expect(invoiceItem.routePath, startsWith('/invoice/'));
    expect(invoices.recordById(invoiceItem.id), isNotNull);
  });

  test('clear() empties the feed', () {
    expect(feed.items, isNotEmpty);
    feed.clear();
    expect(feed.items, isEmpty);
  });

  test('a new scan appears in the feed', () async {
    final before = feed.items.length;
    final emission = feed.watch().first;

    await scans.analyze(DemoScenarios.all.first.toInput());

    final emitted = await emission;
    expect(emitted.length, before + 1);
    expect(emitted.first.kind, ActivityKind.scan);
  });
}
