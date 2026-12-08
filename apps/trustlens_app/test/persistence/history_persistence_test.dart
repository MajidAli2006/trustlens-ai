import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/app/di/service_locator.dart';
import 'package:trustlens_app/features/analysis/data/analysis_history_store.dart';
import 'package:trustlens_app/features/analysis/domain/engine/analysis_engine.dart';
import 'package:trustlens_app/features/analysis/domain/models/analysis_record.dart';
import 'package:trustlens_app/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:trustlens_app/features/demo/demo_scenarios.dart';
import 'package:trustlens_app/features/invoice/data/in_memory_supplier_repository.dart';
import 'package:trustlens_app/features/invoice/data/invoice_history_store.dart';
import 'package:trustlens_app/features/invoice/demo/invoice_demos.dart';
import 'package:trustlens_app/features/invoice/domain/engine/invoice_verifier.dart';
import 'package:trustlens_app/features/invoice/domain/repositories/invoice_repository.dart';

void main() {
  group('record JSON round-trips', () {
    test('AnalysisRecord survives a save/load cycle intact', () {
      final seeds = DemoScenarios.seedRecords(AnalysisEngine());
      for (final record in seeds) {
        final restored = AnalysisRecord.fromJson(record.toJson());
        // Compare the serialised form: the only non-identity across a round
        // trip is that createdAt is normalised to UTC (same instant), which
        // the UI always renders via toLocal().
        expect(restored.toJson(), record.toJson());
        // Evidence text (not part of the API contract) is preserved.
        expect(restored.result.analysedText, record.result.analysedText);
      }
    });

    test('InvoiceRecord preserves matched supplier and comparisons', () {
      final verifier = InvoiceVerifier();
      final suppliers = InMemorySupplierRepository(
        suppliers: InvoiceDemos.suppliers,
      );
      final seeds = InvoiceDemos.seedRecords(verifier, suppliers);

      final changed = seeds.firstWhere((r) => r.result.hasBankDetailChange);
      final restored = InvoiceRecord.fromJson(changed.toJson());

      expect(restored.toJson(), changed.toJson());
      expect(restored.result.matchedSupplier, isNotNull);
      expect(restored.result.comparisons, isNotEmpty);
      expect(restored.result.hasBankDetailChange, isTrue);
    });
  });

  group('history stores', () {
    test('load() is null until something is saved', () async {
      final store = AnalysisHistoryStore(InMemoryKeyValueStore());
      expect(await store.load(), isNull);
    });

    test('a saved history reloads across a simulated restart', () async {
      final backing = InMemoryKeyValueStore();
      final seeds = DemoScenarios.seedRecords(AnalysisEngine());

      await AnalysisHistoryStore(backing).save(seeds);
      // A fresh store over the same backing store mimics a new app launch.
      final restored = await AnalysisHistoryStore(backing).load();

      expect(restored, isNotNull);
      expect(restored!.length, seeds.length);
      expect(restored.first.toJson(), seeds.first.toJson());
    });

    test('corrupt data loads as empty (not null), so demos do not overwrite '
        'it', () async {
      final backing = InMemoryKeyValueStore({
        'trustlens.history.scans.v1': 'not valid json',
      });
      final loaded = await AnalysisHistoryStore(backing).load();
      // Empty, not null: null would be read as a first launch and seed demos
      // over the user's real-but-unreadable history.
      expect(loaded, isNotNull);
      expect(loaded, isEmpty);
    });
  });

  group('startup seeding', () {
    tearDown(() async => sl.reset());

    test('first launch seeds demos and persists them', () async {
      final store = InMemoryKeyValueStore();
      await sl.reset();
      await configureDependencies(store: store);

      expect(sl<AnalysisRepository>().history, isNotEmpty);
      expect(sl<InvoiceRepository>().history, isNotEmpty);
      // The seed was written through, so a later launch would restore it.
      expect(await AnalysisHistoryStore(store).load(), isNotNull);
      expect(await InvoiceHistoryStore(store).load(), isNotNull);
    });

    test('a cleared history is restored empty, not re-seeded', () async {
      final store = InMemoryKeyValueStore();
      // Simulate a previous session where the user cleared everything.
      await AnalysisHistoryStore(store).save(const []);
      await InvoiceHistoryStore(store).save(const []);

      await sl.reset();
      await configureDependencies(store: store);

      expect(sl<AnalysisRepository>().history, isEmpty);
      expect(sl<InvoiceRepository>().history, isEmpty);
    });

    test('corrupt stored history is not re-seeded with demos', () async {
      final store = InMemoryKeyValueStore({
        'trustlens.history.scans.v1': 'not valid json',
      });

      await sl.reset();
      await configureDependencies(store: store);

      // Unreadable history is treated as empty, not as a first launch, so the
      // demo seed is neither shown nor written over the stored data.
      expect(sl<AnalysisRepository>().history, isEmpty);
    });
  });
}
