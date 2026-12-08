import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../domain/models/supplier_record.dart';
import '../../domain/repositories/supplier_repository.dart';

/// Exposes the trusted-supplier directory as reactive state and funnels edits
/// back to the repository. Seeds with the current directory, then follows
/// changes (including those made from the add/edit form on another route).
class SupplierDirectoryCubit extends Cubit<List<SupplierRecord>> {
  SupplierDirectoryCubit(this._repository) : super(const []) {
    emit(_repository.all);
    _subscription = _repository.watch().listen(emit);
  }

  final SupplierRepository _repository;
  late final StreamSubscription<List<SupplierRecord>> _subscription;

  Future<void> save(SupplierRecord supplier) => _repository.upsert(supplier);

  Future<void> delete(String id) => _repository.remove(id);

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
