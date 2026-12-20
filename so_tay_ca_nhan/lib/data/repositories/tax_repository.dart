import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';

class TaxRepository {
  TaxRepository(this._db);
  final AppDatabase _db;

  Stream<List<TaxInsurance>> watch({String? category}) {
    final q = _db.select(_db.taxInsurances)..where((t) => t.deletedAt.isNull());
    if (category != null) q.where((t) => t.category.equals(category));
    q.orderBy([(t) => OrderingTerm.asc(t.category), (t) => OrderingTerm.asc(t.title)]);
    return q.watch();
  }

  Future<void> save({
    String? id,
    required String category,
    required String title,
    required String code,
    required String provider,
    required String initialClinic,
    DateTime? renewalDate,
    required String notes,
  }) =>
      _db.into(_db.taxInsurances).insertOnConflictUpdate(TaxInsurancesCompanion(
        id: Value(id ?? const Uuid().v4()),
        category: Value(category),
        title: Value(title),
        code: Value(code),
        provider: Value(provider),
        initialClinic: Value(initialClinic),
        renewalDate: Value(renewalDate),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> softDelete(String id) =>
      (_db.update(_db.taxInsurances)..where((t) => t.id.equals(id)))
          .write(TaxInsurancesCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) =>
      (_db.update(_db.taxInsurances)..where((t) => t.id.equals(id)))
          .write(const TaxInsurancesCompanion(deletedAt: Value(null)));
}
