import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../data/services/attachment_service.dart';
import '../../data/repositories/document_repository.dart';
import '../common/attachment_strip.dart';
import '../common/widgets.dart';

const kDocumentTypes = ['CCCD', 'Hộ chiếu', 'GPLX', 'Đăng ký xe', 'Bảo hiểm xe'];
const _tableName = 'documents';

final documentRepositoryProvider =
    Provider<DocumentRepository>((ref) => DocumentRepository(ref.watch(databaseProvider)));
final documentsProvider = StreamProvider<List<Document>>((ref) => ref.watch(documentRepositoryProvider).watch());

IconData _iconFor(String type) => switch (type) {
      'CCCD' => Icons.badge,
      'Hộ chiếu' => Icons.travel_explore,
      'GPLX' => Icons.drive_eta,
      'Đăng ký xe' => Icons.directions_car,
      _ => Icons.shield,
    };

class DocumentsPage extends ConsumerWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(documentsProvider);
    final masked = ref.watch(maskSensitiveProvider);
    final repo = ref.read(documentRepositoryProvider);
    return ModuleScaffold(
      title: 'Giấy tờ tùy thân & Đi đường',
      showMaskToggle: true,
      fab: FloatingActionButton.extended(
        onPressed: () => showFormSheet(context, const _DocumentForm()),
        icon: const Icon(Icons.add),
        label: const Text('Thêm giấy tờ'),
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) => list.isEmpty
            ? const EmptyState('Chưa có giấy tờ nào.')
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final d = list[i];
                  return Dismissible(
                    key: ValueKey(d.id),
                    direction: DismissDirection.endToStart,
                    background: const SwipeDeleteBackground(),
                    onDismissed: (_) {
                      repo.softDelete(d.id);
                      showUndoSnack(context, 'Đã xóa ${d.type}', () => repo.restore(d.id));
                    },
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => showFormSheet(context, _DocumentForm(existing: d)),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Icon(_iconFor(d.type)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(d.type, style: Theme.of(context).textTheme.titleSmall)),
                              ExpiryBadge(date: d.expiryDate),
                            ]),
                            const SizedBox(height: 6),
                            Text('Số: ${displaySensitive(d.number, masked)}'),
                            if (d.issuer.isNotEmpty)
                              Text('Nơi cấp: ${d.issuer}', style: Theme.of(context).textTheme.bodySmall),
                            Text(
                              'Cấp: ${formatDate(d.issueDate)}  •  Hết hạn: ${formatDate(d.expiryDate)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            AttachmentThumbs(ownerTable: _tableName, ownerId: d.id),
                          ]),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _DocumentForm extends ConsumerStatefulWidget {
  const _DocumentForm({this.existing});
  final Document? existing;
  @override
  ConsumerState<_DocumentForm> createState() => _DocumentFormState();
}

class _DocumentFormState extends ConsumerState<_DocumentForm> {
  final _key = GlobalKey<FormState>();
  late final String _id = widget.existing?.id ?? const Uuid().v4();
  late final _number = TextEditingController(text: widget.existing?.number ?? '');
  late final _issuer = TextEditingController(text: widget.existing?.issuer ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _type = widget.existing?.type ?? kDocumentTypes.first;
  late DateTime? _issue = widget.existing?.issueDate;
  late DateTime? _expiry = widget.existing?.expiryDate;
  late final AttachmentService _attachments;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _attachments = ref.read(attachmentServiceProvider);
  }

  @override
  void dispose() {
    // Hủy form tạo mới: dọn tệp đã đính kèm dở dang.
    if (!_saved && widget.existing == null) _attachments.removeAllFor(_tableName, _id);
    _number.dispose();
    _issuer.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    await ref.read(documentRepositoryProvider).save(
          id: _id,
          type: _type,
          number: _number.text.trim(),
          issuer: _issuer.text.trim(),
          issueDate: _issue,
          expiryDate: _expiry,
          notes: _notes.text.trim(),
        );
    _saved = true;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: widget.existing == null ? 'Thêm giấy tờ' : 'Sửa giấy tờ',
      formKey: _key,
      onSave: _save,
      children: [
        dropdownField('Loại giấy tờ', _type, kDocumentTypes, (v) => setState(() => _type = v)),
        textField(_number, 'Số giấy tờ', keyboard: TextInputType.visiblePassword),
        textField(_issuer, 'Nơi cấp'),
        DateFieldButton(label: 'Ngày cấp', value: _issue, onChanged: (d) => setState(() => _issue = d)),
        DateFieldButton(label: 'Ngày hết hạn', value: _expiry, onChanged: (d) => setState(() => _expiry = d)),
        textField(_notes, 'Ghi chú', minLines: 2, maxLines: 4),
        AttachmentStrip(ownerTable: _tableName, ownerId: _id, twoSided: true, label: 'Ảnh mặt trước / mặt sau'),
      ],
    );
  }
}
