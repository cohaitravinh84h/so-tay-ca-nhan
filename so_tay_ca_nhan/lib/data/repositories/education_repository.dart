import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

class EducationRepository {
  EducationRepository(this._db);
  final AppDatabase _db;

  Stream<List<Education>> watch({String? category}) {
    final q = _db.select(_db.educations)..where((t) => t.deletedAt.isNull());
    if (category != null) q.where((t) => t.category.equals(category));
    q.orderBy([(t) => OrderingTerm.desc(t.year), (t) => OrderingTerm.asc(t.title)]);
    return q.watch();
  }

  Future<void> save({
    required String id,
    required String category,
    required String title,
    required String institution,
    required String year,
    required String grade,
    required String serial,
    required String notes,
  }) =>
      _db.into(_db.educations).insertOnConflictUpdate(EducationsCompanion(
        id: Value(id),
        category: Value(category),
        title: Value(title),
        institution: Value(institution),
        year: Value(year),
        grade: Value(grade),
        serial: Value(serial),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> softDelete(String id) => (_db.update(_db.educations)..where((t) => t.id.equals(id)))
      .write(EducationsCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) => (_db.update(_db.educations)..where((t) => t.id.equals(id)))
      .write(const EducationsCompanion(deletedAt: Value(null)));
}
