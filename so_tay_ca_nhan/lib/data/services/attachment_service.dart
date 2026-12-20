import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';

/// Lưu ảnh/PDF đính kèm thành tệp trong thư mục riêng của app.
/// Giai đoạn 2: tệp sẽ được mã hóa AES-GCM (cột nonce/checksum đã có sẵn).
class AttachmentService {
  AttachmentService(this._db);
  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Attachment>> watchFor(String ownerTable, String ownerId) {
    final q = _db.select(_db.attachments)
      ..where((t) =>
          t.deletedAt.isNull() & t.ownerTable.equals(ownerTable) & t.ownerId.equals(ownerId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return q.watch();
  }

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'attachments'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> addFromPath({
    required String ownerTable,
    required String ownerId,
    required String sourcePath,
    String side = 'page',
  }) async {
    final dir = await _dir();
    final ext = p.extension(sourcePath).toLowerCase();
    final dest = p.join(dir.path, '${_uuid.v4()}$ext');
    final file = await File(sourcePath).copy(dest);
    final mime = ext == '.pdf'
        ? 'application/pdf'
        : ext == '.png'
            ? 'image/png'
            : 'image/jpeg';
    await _db.into(_db.attachments).insert(AttachmentsCompanion.insert(
          id: _uuid.v4(),
          ownerTable: ownerTable,
          ownerId: ownerId,
          side: Value(side),
          mime: mime,
          filePath: dest,
          sizeBytes: Value(await file.length()),
        ));
  }

  Future<void> remove(Attachment a) async {
    final f = File(a.filePath);
    if (await f.exists()) await f.delete();
    await (_db.delete(_db.attachments)..where((t) => t.id.equals(a.id))).go();
  }

  Future<void> removeAllFor(String ownerTable, String ownerId) async {
    final rows = await (_db.select(_db.attachments)
          ..where((t) => t.ownerTable.equals(ownerTable) & t.ownerId.equals(ownerId)))
        .get();
    for (final a in rows) {
      await remove(a);
    }
  }
}
