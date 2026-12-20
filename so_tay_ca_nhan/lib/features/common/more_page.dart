import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../data/services/backup_import_service.dart';

class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      final bytes = picked?.files.single.bytes;
      if (bytes == null) return;
      final result = await BackupImportService(ref.read(databaseProvider))
          .importJsonString(utf8.decode(bytes));
      final detail = result.counts.entries.map((e) => '${e.key}: ${e.value}').join(', ');
      final skipped = result.skippedImages > 0
          ? '\n${result.skippedImages} ảnh đính kèm chưa nhập (hỗ trợ ở giai đoạn 2).'
          : '';
      messenger.showSnackBar(SnackBar(content: Text('Đã nhập ${result.total} mục ($detail).$skipped')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Không nhập được: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Tất cả phân hệ', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final m in kModules)
          Card(
            child: ListTile(
              leading: Icon(m.icon),
              title: Text(m.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/module/${m.id}'),
            ),
          ),
        const SizedBox(height: 20),
        Text('Dữ liệu', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Nhập sao lưu từ bản web cũ'),
            subtitle: const Text('Chọn file sotay_canhan_backup_*.json'),
            onTap: () => _import(context, ref),
          ),
        ),
      ],
    );
  }
}
