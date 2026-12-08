import '../models/supplier_record.dart';

/// Read access to the trusted-supplier directory. The presentation and
/// verification layers depend only on this interface, not on any data source.
abstract interface class SupplierRepository {
  /// All known suppliers.
  List<SupplierRecord> get all;

  /// Looks up a supplier by id.
  SupplierRecord? byId(String id);

  /// Finds the best matching supplier for an invoice's extracted details,
  /// preferring an email-domain match over a name match. Returns null when no
  /// confident match exists.
  SupplierRecord? match({String? name, String? emailDomain});

  /// A reactive view of the directory for lists that update as it changes.
  Stream<List<SupplierRecord>> watch();

  /// Adds a new supplier, or replaces the existing one with the same id.
  Future<void> upsert(SupplierRecord supplier);

  /// Removes the supplier with [id], if present.
  Future<void> remove(String id);
}
