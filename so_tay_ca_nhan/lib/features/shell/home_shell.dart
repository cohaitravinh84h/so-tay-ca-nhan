import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  static const _tabs = [
    ('/', Icons.dashboard_outlined, Icons.dashboard, 'Tổng quan'),
    ('/journal', Icons.edit_note_outlined, Icons.edit_note, 'Nhật ký'),
    ('/sos', Icons.emergency_outlined, Icons.emergency, 'SOS'),
    ('/more', Icons.apps_outlined, Icons.apps, 'Thêm'),
  ];

  int get _index {
    if (location.startsWith('/journal')) return 1;
    if (location.startsWith('/sos')) return 2;
    if (location.startsWith('/more') || location.startsWith('/module')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => context.go(_tabs[i].$1),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(
              icon: Icon(t.$2, color: t.$1 == '/sos' ? AppColors.sos : null),
              selectedIcon: Icon(t.$3, color: t.$1 == '/sos' ? AppColors.sos : null),
              label: t.$4,
            ),
        ],
      ),
    );
  }
}
