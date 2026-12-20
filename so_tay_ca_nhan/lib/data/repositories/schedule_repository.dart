import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';

class ScheduleRepository {
  ScheduleRepository(this._db);
  final AppDatabase _db;

  Stream<List<Schedule>> watch({String? type}) {
    final q = _db.select(_db.schedules)..where((t) => t.deletedAt.isNull());
    if (type != null) q.where((t) => t.type.equals(type));
    q.orderBy([(t) => OrderingTerm.asc(t.date), (t) => OrderingTerm.asc(t.time)]);
    return q.watch();
  }

  Future<void> save({
    String? id,
    required String title,
    required String type,
    required DateTime date,
    required String time,
    required String location,
    required String transport,
    required int budgetVnd,
    required String status,
    required String notes,
  }) =>
      _db.into(_db.schedules).insertOnConflictUpdate(SchedulesCompanion(
        id: Value(id ?? const Uuid().v4()),
        title: Value(title),
        type: Value(type),
        date: Value(date),
        time: Value(time),
        location: Value(location),
        transport: Value(transport),
        budgetVnd: Value(budgetVnd),
        status: Value(status),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> softDelete(String id) => (_db.update(_db.schedules)..where((t) => t.id.equals(id)))
      .write(SchedulesCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) => (_db.update(_db.schedules)..where((t) => t.id.equals(id)))
      .write(const SchedulesCompanion(deletedAt: Value(null)));
}
