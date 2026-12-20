import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../common/call_helpers.dart';
import '../dashboard/dashboard_providers.dart';

/// Giai đoạn 1: số khẩn cấp quốc gia (gọi + sao chép).
/// Giai đoạn 3 sẽ thêm: công an / bệnh viện gần nhất theo GPS và danh bạ SOS cá nhân.
class SosPage extends ConsumerWidget {
  const SosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(emergencyNumbersProvider).valueOrNull ?? const [];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('SOS khẩn cấp', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Số khẩn cấp quốc gia'),
        const SizedBox(height: 12),
        for (final n in numbers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.sos,
                  foregroundColor: Colors.white,
                  child: Icon(Icons.phone),
                ),
                title: Text(n.label),
                subtitle: Text('${n.number}  •  ${n.badge}'),
                trailing: IconButton(
                  tooltip: 'Sao chép',
                  icon: const Icon(Icons.copy),
                  onPressed: () => copyText(context, n.number, n.number),
                ),
                onTap: () => callNumber(context, n.number),
              ),
            ),
          ),
        const SizedBox(height: 8),
        const Card(
          child: ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Công an & bệnh viện gần bạn'),
            subtitle: Text('Sẽ tự tìm theo vị trí GPS ở Giai đoạn 3, kèm nhãn "cần xác minh" cho số lấy từ bản đồ.'),
          ),
        ),
      ],
    );
  }
}
