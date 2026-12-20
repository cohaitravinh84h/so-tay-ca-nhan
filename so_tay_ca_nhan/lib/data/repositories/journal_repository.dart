import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';

class JournalRepository {
  JournalRepository(this._db);
  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Journal>> watch({String query = '', String? status}) {
    final q = _db.select(_db.journals)..where((t) => t.deletedAt.isNull());
    if (status != null) q.where((t) => t.status.equals(status));
    final text = query.trim();
    if (text.isNotEmpty) {
      q.where((t) => t.title.like('%$text%') | t.content.like('%$text%'));
    }
    q.orderBy([
      (t) => OrderingTerm.desc(t.date),
      (t) => OrderingTerm.desc(t.updatedAt),
    ]);
    return q.watch();
  }

  Future<void> save({
    String? id,
    required DateTime date,
    required String title,
    required String content,
    required String status,
    String? projectId,
  }) async {
    final now = DateTime.now();
    if (id == null) {
      await _db.into(_db.journals).insert(JournalsCompanion.insert(
            id: _uuid.v4(),
            date: date,
            title: title,
            content: Value(content),
            status: Value(status),
            projectId: Value(projectId ?? 'default'),
          ));
    } else {
      await (_db.update(_db.journals)..where((t) => t.id.equals(id))).write(
        JournalsCompanion(
          date: Value(date),
          title: Value(title),
          content: Value(content),
          status: Value(status),
          projectId: Value(projectId ?? 'default'),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Xóa mềm để sau này đồng bộ được.
  Future<void> softDelete(String id) =>
      (_db.update(_db.journals)..where((t) => t.id.equals(id))).write(
        JournalsCompanion(deletedAt: Value(DateTime.now())),
      );

  Future<void> restore(String id) =>
      (_db.update(_db.journals)..where((t) => t.id.equals(id))).write(
        const JournalsCompanion(deletedAt: Value(null)),
      );
}
