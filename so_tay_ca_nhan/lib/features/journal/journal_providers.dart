import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import '../../data/repositories/journal_repository.dart';

const kJournalStatuses = ['Đang xử lý', 'Hoàn thành', 'Cần theo dõi'];

final journalRepositoryProvider =
    Provider<JournalRepository>((ref) => JournalRepository(ref.watch(databaseProvider)));

final journalQueryProvider = StateProvider<String>((ref) => '');
final journalStatusFilterProvider = StateProvider<String?>((ref) => null);

final journalsProvider = StreamProvider<List<Journal>>((ref) {
  final repo = ref.watch(journalRepositoryProvider);
  return repo.watch(
    query: ref.watch(journalQueryProvider),
    status: ref.watch(journalStatusFilterProvider),
  );
});
