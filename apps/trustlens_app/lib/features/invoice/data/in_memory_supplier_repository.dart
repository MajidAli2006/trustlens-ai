import 'dart:async';

import '../domain/models/supplier_record.dart';
import '../domain/repositories/supplier_repository.dart';

/// User-editable supplier directory backed by an in-memory list.
///
/// It stays persistence-agnostic: it simply emits the directory on every change
/// so a caller (the composition root) can write it through to storage, exactly
/// as the history repositories do. Matching prefers an email-domain hit over a
/// name hit — the stronger signal of identity.
class InMemorySupplierRepository implements SupplierRepository {
  InMemorySupplierRepository({required List<SupplierRecord> suppliers})
    : _suppliers = List.of(suppliers);

  final List<SupplierRecord> _suppliers;
  final _controller = StreamController<List<SupplierRecord>>.broadcast();

  @override
  List<SupplierRecord> get all => List.unmodifiable(_suppliers);

  @override
  Stream<List<SupplierRecord>> watch() => _controller.stream;

  @override
  SupplierRecord? byId(String id) {
    for (final s in _suppliers) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  SupplierRecord? match({String? name, String? emailDomain}) {
    // Prefer an email-domain match — it is the stronger signal of identity.
    for (final s in _suppliers) {
      if (s.matchesEmailDomain(emailDomain)) return s;
    }
    for (final s in _suppliers) {
      if (s.matchesName(name)) return s;
    }
    return null;
  }

  @override
  Future<void> upsert(SupplierRecord supplier) async {
    final index = _suppliers.indexWhere((s) => s.id == supplier.id);
    if (index >= 0) {
      _suppliers[index] = supplier;
    } else {
      _suppliers.insert(0, supplier);
    }
    _controller.add(all);
  }

  @override
  Future<void> remove(String id) async {
    _suppliers.removeWhere((s) => s.id == id);
    _controller.add(all);
  }

  void dispose() => _controller.close();
}
