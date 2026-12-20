import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/common/module_placeholder_page.dart';
import '../features/common/more_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/documents/documents_page.dart';
import '../features/education/education_page.dart';
import '../features/journal/journal_page.dart';
import '../features/profile/profile_page.dart';
import '../features/qr/qr_page.dart';
import '../features/schedule/schedule_page.dart';
import '../features/shell/home_shell.dart';
import '../features/sos/sos_page.dart';
import '../features/tax/tax_page.dart';

/// Các phân hệ; Bản đồ & Thời tiết mở trang giữ chỗ cho tới Giai đoạn 3.
class ModuleInfo {
  const ModuleInfo(this.id, this.label, this.icon, this.phase);
  final String id;
  final String label;
  final IconData icon;
  final String phase;
}

const kModules = <ModuleInfo>[
  ModuleInfo('schedule', 'Lịch làm việc & Công tác', Icons.event, 'Giai đoạn 1'),
  ModuleInfo('profile', 'Profile cá nhân', Icons.badge, 'Giai đoạn 1'),
  ModuleInfo('documents', 'Giấy tờ tùy thân & Đi đường', Icons.credit_card, 'Giai đoạn 1'),
  ModuleInfo('education', 'Bằng cấp & Học bạ', Icons.school, 'Giai đoạn 1'),
  ModuleInfo('tax', 'Thuế & Bảo hiểm', Icons.health_and_safety, 'Giai đoạn 1'),
  ModuleInfo('qr', 'Ví QR Thanh toán', Icons.qr_code_2, 'Giai đoạn 1'),
  ModuleInfo('map', 'Định vị, Tiện ích & Giao thông', Icons.map, 'Giai đoạn 3'),
  ModuleInfo('weather', 'Dự báo thời tiết', Icons.wb_sunny, 'Giai đoạn 3'),
];

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => HomeShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const DashboardPage()),
          GoRoute(path: '/journal', builder: (_, __) => const JournalPage()),
          GoRoute(path: '/sos', builder: (_, __) => const SosPage()),
          GoRoute(path: '/more', builder: (_, __) => const MorePage()),
          GoRoute(
            path: '/module/:id',
            builder: (_, state) {
              final id = state.pathParameters['id']!;
              switch (id) {
                case 'schedule':
                  return const SchedulePage();
                case 'profile':
                  return const ProfilePage();
                case 'documents':
                  return const DocumentsPage();
                case 'education':
                  return const EducationPage();
                case 'tax':
                  return const TaxPage();
                case 'qr':
                  return const QrPage();
              }
              final info = kModules.firstWhere((m) => m.id == id, orElse: () => kModules.first);
              return ModulePlaceholderPage(info: info);
            },
          ),
        ],
      ),
    ],
  );
});
