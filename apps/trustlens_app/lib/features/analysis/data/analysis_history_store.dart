import 'dart:convert';

import 'package:core/core.dart';

import '../domain/models/analysis_record.dart';

/// Persists scan history as JSON in a [KeyValueStore]. [load] returns null only
/// when nothing has ever been saved, so the caller can distinguish a first
/// launch (seed the demos) from a history the user cleared (an empty list).
/// Corrupt or outdated data also returns an empty list — never null — so the
/// demo seed is not written over the user's real-but-unreadable history.
class AnalysisHistoryStore {
  const AnalysisHistoryStore(this._store);

  final KeyValueStore _store;

  static const _key = 'trustlens.history.scans.v1';

  Future<List<AnalysisRecord>?> load() async {
    final raw = await _store.read(_key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => AnalysisRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object {
      // Present but unreadable: treat as empty, not as a first launch, so the
      // seed is not persisted over it.
      return const <AnalysisRecord>[];
    }
  }

  Future<void> save(List<AnalysisRecord> records) async {
    final encoded = jsonEncode(records.map((r) => r.toJson()).toList());
    await _store.write(_key, encoded);
  }
}
