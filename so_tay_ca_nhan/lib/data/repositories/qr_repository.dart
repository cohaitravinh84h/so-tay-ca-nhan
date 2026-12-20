import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

class QrRepository {
  QrRepository(this._db);
  final AppDatabase _db;

  Stream<List<QrWallet>> watch() {
    final q = _db.select(_db.qrWallets)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.kind), (t) => OrderingTerm.asc(t.bankName)]);
    return q.watch();
  }

  Future<void> save({
    required String id,
    required String kind,
    required String bankName,
    required String bankBin,
    required String accountNumber,
    required String accountHolder,
    required String note,
  }) =>
      _db.into(_db.qrWallets).insertOnConflictUpdate(QrWalletsCompanion(
        id: Value(id),
        kind: Value(kind),
        bankName: Value(bankName),
        bankBin: Value(bankBin),
        accountNumber: Value(accountNumber),
        accountHolder: Value(accountHolder),
        note: Value(note),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> softDelete(String id) => (_db.update(_db.qrWallets)..where((t) => t.id.equals(id)))
      .write(QrWalletsCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) => (_db.update(_db.qrWallets)..where((t) => t.id.equals(id)))
      .write(const QrWalletsCompanion(deletedAt: Value(null)));
}
