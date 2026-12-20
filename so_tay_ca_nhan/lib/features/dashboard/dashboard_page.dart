import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../common/call_helpers.dart';
import 'dashboard_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeJournalsCountProvider).valueOrNull ?? 0;
    final upcoming = ref.watch(upcomingSchedulesProvider).valueOrNull ?? const [];
    final expiring = ref.watch(expiringItemsProvider);
    final traffic = ref.watch(openTrafficAlertsProvider).valueOrNull ?? const [];
    final sos = ref.watch(emergencyNumbersProvider).valueOrNull ?? const [];
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Tổng quan', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        Text(formatDate(DateTime.now()), style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),

        // Dải gọi nhanh SOS
        Card(
          color: AppColors.sos.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.emergency, color: AppColors.sos, size: 18),
                  const SizedBox(width: 6),
                  Text('Gọi nhanh khẩn cấp', style: theme.textTheme.titleSmall),
                  const Spacer(),
                  TextButton(onPressed: () => context.go('/sos'), child: const Text('Xem tất cả')),
                ]),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final n in sos.take(4))
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(foregroundColor: AppColors.sos),
                        onPressed: () => callNumber(context, n.number),
                        child: Text('${n.number}  ${n.badge}'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Thống kê nhanh
        Row(children: [
          Expanded(child: _Stat(label: 'Việc đang mở', value: '$active', icon: Icons.edit_note)),
          const SizedBox(width: 12),
          Expanded(child: _Stat(label: 'Lịch sắp tới', value: '${upcoming.length}', icon: Icons.event)),
          const SizedBox(width: 12),
          Expanded(
              child: _Stat(
                  label: 'Sắp hết hạn',
                  value: '${expiring.length}',
                  icon: Icons.hourglass_bottom,
                  alert: expiring.isNotEmpty)),
        ]),
        const SizedBox(height: 16),

        _Section(
          title: 'Lịch sắp tới',
          empty: 'Chưa có lịch sắp tới.',
          children: [
            for (final s in upcoming)
              ListTile(
                dense: true,
                leading: Icon(s.type == 'Công tác' ? Icons.flight_takeoff : Icons.groups),
                title: Text(s.title),
                subtitle: Text('${formatDate(s.date)} ${s.time}  •  ${s.location}'),
                trailing: s.budgetVnd > 0 ? Text(formatVnd(s.budgetVnd)) : null,
              ),
          ],
        ),
        const SizedBox(height: 12),

        _Section(
          title: 'Giấy tờ / Bảo hiểm sắp hết hạn (≤ $kExpiryWarningDays ngày)',
          empty: 'Không có mục nào sắp hết hạn.',
          children: [
            for (final e in expiring)
              ListTile(
                dense: true,
                leading: Icon(Icons.warning_amber,
                    color: e.days < 0 ? AppColors.sos : AppColors.warn),
                title: Text(e.title),
                subtitle: Text('${e.kind} • ${formatDate(e.date)}'),
                trailing: Text(
                  e.days < 0 ? 'Quá hạn ${-e.days} ngày' : 'Còn ${e.days} ngày',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: e.days < 0 ? AppColors.sos : AppColors.warn),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        _Section(
          title: 'Cảnh báo giao thông đang mở',
          empty: 'Không có cảnh báo giao thông.',
          children: [
            for (final a in traffic)
              ListTile(
                dense: true,
                leading: const Icon(Icons.traffic, color: AppColors.warn),
                title: Text(a.road),
                subtitle: Text('${a.severity}${a.note.isEmpty ? '' : ' • ${a.note}'}'),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Thẻ thời tiết: giữ chỗ cho Giai đoạn 3 (Open-Meteo + cache offline)
        Card(
          child: ListTile(
            leading: const Icon(Icons.wb_sunny_outlined),
            title: const Text('Thời tiết hiện tại'),
            subtitle: const Text('Sẽ hiển thị ở Giai đoạn 3 (Open-Meteo, có cache offline).'),
            onTap: () => context.go('/module/weather'),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon, this.alert = false});
  final String label;
  final String value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final color = alert ? AppColors.warn : Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.empty, required this.children});
  final String title;
  final String empty;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(empty, style: Theme.of(context).textTheme.bodySmall),
            )
          else
            ...children,
        ]),
      ),
    );
  }
}
