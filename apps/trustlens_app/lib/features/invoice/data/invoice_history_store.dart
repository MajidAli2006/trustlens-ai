import 'dart:convert';

import 'package:core/core.dart';

import '../domain/repositories/invoice_repository.dart';

/// Persists invoice-verification history as JSON in a [KeyValueStore]. [load]
/// returns null only when nothing has ever been saved, so a first launch is
/// told apart from a history the user cleared. Corrupt or outdated data returns
/// an empty list — never null — so the seed is not written over it.
class InvoiceHistoryStore {
  const InvoiceHistoryStore(this._store);

  final KeyValueStore _store;

  static const _key = 'trustlens.history.invoices.v1';

  Future<List<InvoiceRecord>?> load() async {
    final raw = await _store.read(_key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => InvoiceRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object {
      // Present but unreadable: treat as empty, not as a first launch.
      return const <InvoiceRecord>[];
    }
  }

  Future<void> save(List<InvoiceRecord> records) async {
    final encoded = jsonEncode(records.map((r) => r.toJson()).toList());
    await _store.write(_key, encoded);
  }
}
