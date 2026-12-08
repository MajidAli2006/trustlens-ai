import 'dart:convert';

import 'package:core/core.dart';

import '../domain/models/supplier_record.dart';

/// Persists the trusted-supplier directory as JSON in a [KeyValueStore]. [load]
/// returns null only when nothing has ever been saved, so a first launch (seed
/// the demo directory) is told apart from a directory the user has emptied.
/// Corrupt or outdated data returns an empty list — never null — so the seed is
/// not written over it.
class SupplierStore {
  const SupplierStore(this._store);

  final KeyValueStore _store;

  static const _key = 'trustlens.suppliers.v1';

  Future<List<SupplierRecord>?> load() async {
    final raw = await _store.read(_key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => SupplierRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object {
      // Present but unreadable: treat as empty, not as a first launch.
      return const <SupplierRecord>[];
    }
  }

  Future<void> save(List<SupplierRecord> suppliers) async {
    final encoded = jsonEncode(suppliers.map((s) => s.toJson()).toList());
    await _store.write(_key, encoded);
  }
}
