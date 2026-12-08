import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/invoice/data/in_memory_supplier_repository.dart';
import 'package:trustlens_app/features/invoice/data/supplier_store.dart';
import 'package:trustlens_app/features/invoice/domain/models/invoice.dart';
import 'package:trustlens_app/features/invoice/domain/models/supplier_record.dart';

SupplierRecord _supplier({
  String id = 'sup_1',
  String name = 'Acme Trading Ltd',
  List<String> domains = const ['acme-trading.co.uk'],
}) => SupplierRecord(
  id: id,
  name: name,
  emailDomains: domains,
  bankDetails: const BankDetails(
    accountNumber: '12345678',
    sortCode: '11-22-33',
  ),
);

void main() {
  group('InMemorySupplierRepository', () {
    test('upsert inserts a new supplier and can be looked up', () async {
      final repo = InMemorySupplierRepository(suppliers: const []);
      addTearDown(repo.dispose);

      await repo.upsert(_supplier());

      expect(repo.all, hasLength(1));
      expect(repo.byId('sup_1')?.name, 'Acme Trading Ltd');
    });

    test(
      'upsert with an existing id replaces rather than duplicates',
      () async {
        final repo = InMemorySupplierRepository(suppliers: [_supplier()]);
        addTearDown(repo.dispose);

        await repo.upsert(_supplier(name: 'Acme Trading PLC'));

        expect(repo.all, hasLength(1));
        expect(repo.byId('sup_1')?.name, 'Acme Trading PLC');
      },
    );

    test('remove deletes the supplier', () async {
      final repo = InMemorySupplierRepository(suppliers: [_supplier()]);
      addTearDown(repo.dispose);

      await repo.remove('sup_1');

      expect(repo.all, isEmpty);
      expect(repo.byId('sup_1'), isNull);
    });

    test('watch emits the directory on every change', () async {
      final repo = InMemorySupplierRepository(suppliers: const []);
      addTearDown(repo.dispose);

      final emission = repo.watch().first;
      await repo.upsert(_supplier());

      expect(await emission, hasLength(1));
    });

    test('a newly added supplier is then matched by email domain', () async {
      final repo = InMemorySupplierRepository(suppliers: const []);
      addTearDown(repo.dispose);
      expect(repo.match(emailDomain: 'acme-trading.co.uk'), isNull);

      await repo.upsert(_supplier());

      expect(repo.match(emailDomain: 'acme-trading.co.uk')?.id, 'sup_1');
    });
  });

  group('SupplierStore', () {
    test('load() is null until something is saved', () async {
      final store = SupplierStore(InMemoryKeyValueStore());
      expect(await store.load(), isNull);
    });

    test('a saved directory reloads across a simulated restart', () async {
      final backing = InMemoryKeyValueStore();
      final suppliers = [_supplier(), _supplier(id: 'sup_2', name: 'Beta Co')];

      await SupplierStore(backing).save(suppliers);
      final restored = await SupplierStore(backing).load();

      expect(restored, hasLength(2));
      expect(
        restored!.map((s) => s.toJson()),
        suppliers.map((s) => s.toJson()),
      );
    });
  });
}
