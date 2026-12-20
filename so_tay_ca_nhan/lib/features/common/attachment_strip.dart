import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';

import '../../core/db/app_database.dart';
import '../../core/providers.dart';

/// Dải ảnh/PDF đính kèm của một mục. [twoSided] = ảnh đầu là mặt trước, ảnh hai là mặt sau.
class AttachmentStrip extends ConsumerWidget {
  const AttachmentStrip({
    super.key,
    required this.ownerTable,
    required this.ownerId,
    this.twoSided = false,
    this.allowPdf = false,
    this.label = 'Ảnh đính kèm',
  });
  final String ownerTable;
  final String ownerId;
  final bool twoSided;
  final bool allowPdf;
  final String label;

  Future<void> _add(BuildContext context, WidgetRef ref, int existing, String how) async {
    final svc = ref.read(attachmentServiceProvider);
    final side = twoSided ? (existing == 0 ? 'front' : existing == 1 ? 'back' : 'page') : 'page';
    String? path;
    if (how == 'file') {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );
      path = r?.files.single.path;
    } else {
      final x = await ImagePicker().pickImage(
        source: how == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2000,
      );
      path = x?.path;
    }
    if (path == null) return;
    await svc.addFromPath(ownerTable: ownerTable, ownerId: ownerId, sourcePath: path, side: side);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(attachmentsProvider((ownerTable, ownerId))).valueOrNull ?? const <Attachment>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: 'Thêm',
            icon: const Icon(Icons.add_a_photo_outlined),
            onSelected: (v) => _add(context, ref, items.length, v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'camera', child: Text('Chụp ảnh')),
              const PopupMenuItem(value: 'gallery', child: Text('Chọn từ thư viện')),
              if (allowPdf) const PopupMenuItem(value: 'file', child: Text('Chọn tệp (PDF/ảnh)')),
            ],
          ),
        ]),
        if (items.isEmpty)
          Text('Chưa có tệp nào.', style: Theme.of(context).textTheme.bodySmall)
        else
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => _Thumb(
                attachment: items[i],
                onDelete: () => ref.read(attachmentServiceProvider).remove(items[i]),
              ),
            ),
          ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.attachment, required this.onDelete});
  final Attachment attachment;
  final VoidCallback onDelete;

  bool get _isPdf => attachment.mime == 'application/pdf';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => openAttachment(context, attachment),
      onLongPress: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Xóa tệp đính kèm?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
            ],
          ),
        );
        if (ok == true) onDelete();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 128,
          color: scheme.surfaceContainerHighest,
          child: _isPdf
              ? const Center(child: Icon(Icons.picture_as_pdf, size: 40))
              : Image.file(File(attachment.filePath), fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image))),
        ),
      ),
    );
  }
}

Future<void> openAttachment(BuildContext context, Attachment a) async {
  if (a.mime == 'application/pdf') {
    await OpenFilex.open(a.filePath);
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
      body: Center(child: InteractiveViewer(maxScale: 5, child: Image.file(File(a.filePath)))),
    ),
  ));
}

/// Hàng ảnh nhỏ (chỉ xem) dùng trong thẻ danh sách.
class AttachmentThumbs extends ConsumerWidget {
  const AttachmentThumbs({super.key, required this.ownerTable, required this.ownerId});
  final String ownerTable;
  final String ownerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(attachmentsProvider((ownerTable, ownerId))).valueOrNull ?? const <Attachment>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(spacing: 6, children: [
        for (final a in items)
          InkWell(
            onTap: () => openAttachment(context, a),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 56,
                height: 40,
                child: a.mime == 'application/pdf'
                    ? const Icon(Icons.picture_as_pdf)
                    : Image.file(File(a.filePath), fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
              ),
            ),
          ),
      ]),
    );
  }
}
