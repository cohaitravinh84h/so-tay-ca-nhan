import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/services/attachment_service.dart';
import 'db/app_database.dart';

/// DB duy nhất của ứng dụng. UI không truy cập trực tiếp - đi qua repository/provider.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// true = che số nhạy cảm (mặc định). Giai đoạn 2 sẽ yêu cầu PIN/sinh trắc để hiện.
final maskSensitiveProvider = StateProvider<bool>((ref) => true);

final attachmentServiceProvider =
    Provider<AttachmentService>((ref) => AttachmentService(ref.watch(databaseProvider)));

/// Tệp đính kèm theo (bảng chủ, id chủ).
final attachmentsProvider =
    StreamProvider.family<List<Attachment>, (String, String)>((ref, key) {
  return ref.watch(attachmentServiceProvider).watchFor(key.$1, key.$2);
});
