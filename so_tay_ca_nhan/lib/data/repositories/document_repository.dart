import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

class DocumentRepository {
  DocumentRepository(this._db);
  final AppDatabase _db;

  Stream<List<Document>> watch() {
    final q = _db.select(_db.documents)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.type)]);
    return q.watch();
  }

  Future<void> save({
    required String id,
    required String type,
    required String number,
    required String issuer,
    DateTime? issueDate,
    DateTime? expiryDate,
    required String notes,
  }) =>
      _db.into(_db.documents).insertOnConflictUpdate(DocumentsCompanion(
        id: Value(id),
        type: Value(type),
        number: Value(number),
        issuer: Value(issuer),
        issueDate: Value(issueDate),
        expiryDate: Value(expiryDate),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> softDelete(String id) => (_db.update(_db.documents)..where((t) => t.id.equals(id)))
      .write(DocumentsCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) => (_db.update(_db.documents)..where((t) => t.id.equals(id)))
      .write(const DocumentsCompanion(deletedAt: Value(null)));
}
