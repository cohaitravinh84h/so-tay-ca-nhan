import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import 'journal_form.dart';
import 'journal_providers.dart';

class JournalPage extends ConsumerWidget {
  const JournalPage({super.key});

  Color _statusColor(String s) => switch (s) {
        'Hoàn thành' => AppColors.ok,
        'Cần theo dõi' => AppColors.warn,
        _ => Colors.indigo,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journals = ref.watch(journalsProvider);
    final filter = ref.watch(journalStatusFilterProvider);
    final repo = ref.read(journalRepositoryProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showJournalForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Thêm nhật ký'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nhật ký công việc',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Tìm theo tiêu đề hoặc nội dung',
                    isDense: true,
                  ),
                  onChanged: (v) => ref.read(journalQueryProvider.notifier).state = v,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    ChoiceChip(
                      label: const Text('Tất cả'),
                      selected: filter == null,
                      onSelected: (_) => ref.read(journalStatusFilterProvider.notifier).state = null,
                    ),
                    for (final s in kJournalStatuses) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(s),
                        selected: filter == s,
                        onSelected: (_) => ref.read(journalStatusFilterProvider.notifier).state = s,
                      ),
                    ],
                  ]),
                ),
              ],
            ),
          ),
          Expanded(
            child: journals.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Lỗi: $e')),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(child: Text('Chưa có nhật ký nào.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final j = items[i];
                    return Dismissible(
                      key: ValueKey(j.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: AppColors.sos,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        repo.softDelete(j.id);
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(SnackBar(
                            content: Text('Đã xóa "${j.title}"'),
                            action: SnackBarAction(label: 'Hoàn tác', onPressed: () => repo.restore(j.id)),
                          ));
                      },
                      child: _JournalCard(
                        journal: j,
                        color: _statusColor(j.status),
                        onTap: () => showJournalForm(context, ref, existing: j),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _JournalCard extends StatelessWidget {
  const _JournalCard({required this.journal, required this.color, required this.onTap});
  final Journal journal;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(journal.status,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
                ),
                const Spacer(),
                Text(formatDate(journal.date), style: theme.textTheme.bodySmall),
              ]),
              const SizedBox(height: 8),
              Text(journal.title, style: theme.textTheme.titleSmall),
              if (journal.content.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(journal.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
