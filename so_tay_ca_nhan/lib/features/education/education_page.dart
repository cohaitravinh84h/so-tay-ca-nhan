import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import '../../data/services/attachment_service.dart';
import '../../data/repositories/education_repository.dart';
import '../common/attachment_strip.dart';
import '../common/widgets.dart';

const kEducationCategories = ['Bằng cấp', 'Bảng điểm', 'Ngoại ngữ', 'Nghề nghiệp'];
const _tableName = 'educations';

final educationRepositoryProvider =
    Provider<EducationRepository>((ref) => EducationRepository(ref.watch(databaseProvider)));
final educationFilterProvider = StateProvider<String?>((ref) => null);
final educationsProvider = StreamProvider<List<Education>>((ref) =>
    ref.watch(educationRepositoryProvider).watch(category: ref.watch(educationFilterProvider)));

class EducationPage extends ConsumerWidget {
  const EducationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(educationsProvider);
    final masked = ref.watch(maskSensitiveProvider);
    final repo = ref.read(educationRepositoryProvider);
    return ModuleScaffold(
      title: 'Bằng cấp & Học bạ',
      showMaskToggle: true,
      fab: FloatingActionButton.extended(
        onPressed: () => showFormSheet(context, const _EducationForm()),
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
      body: Column(children: [
        const SizedBox(height: 8),
        FilterChips(
          options: kEducationCategories,
          selected: ref.watch(educationFilterProvider),
          onSelected: (v) => ref.read(educationFilterProvider.notifier).state = v,
        ),
        Expanded(
          child: items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Lỗi: $e')),
            data: (list) => list.isEmpty
                ? const EmptyState('Chưa có bằng cấp / chứng chỉ nào.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final e = list[i];
                      return Dismissible(
                        key: ValueKey(e.id),
                        direction: DismissDirection.endToStart,
                        background: const SwipeDeleteBackground(),
                        onDismissed: (_) {
                          repo.softDelete(e.id);
                          showUndoSnack(context, 'Đã xóa "${e.title}"', () => repo.restore(e.id));
                        },
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => showFormSheet(context, _EducationForm(existing: e)),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(e.category, style: Theme.of(context).textTheme.labelMedium),
                                const SizedBox(height: 4),
                                Text(e.title, style: Theme.of(context).textTheme.titleSmall),
                                if (e.institution.isNotEmpty || e.year.isNotEmpty)
                                  Text(
                                    [e.institution, e.year].where((x) => x.isNotEmpty).join(' • '),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                if (e.grade.isNotEmpty)
                                  Text('Xếp loại/điểm: ${e.grade}', style: Theme.of(context).textTheme.bodySmall),
                                if (e.serial.isNotEmpty)
                                  Text('Số hiệu: ${displaySensitive(e.serial, masked)}',
                                      style: Theme.of(context).textTheme.bodySmall),
                                AttachmentThumbs(ownerTable: _tableName, ownerId: e.id),
                              ]),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ]),
    );
  }
}

class _EducationForm extends ConsumerStatefulWidget {
  const _EducationForm({this.existing});
  final Education? existing;
  @override
  ConsumerState<_EducationForm> createState() => _EducationFormState();
}

class _EducationFormState extends ConsumerState<_EducationForm> {
  final _key = GlobalKey<FormState>();
  late final String _id = widget.existing?.id ?? const Uuid().v4();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _institution = TextEditingController(text: widget.existing?.institution ?? '');
  late final _year = TextEditingController(text: widget.existing?.year ?? '');
  late final _grade = TextEditingController(text: widget.existing?.grade ?? '');
  late final _serial = TextEditingController(text: widget.existing?.serial ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _category = widget.existing?.category ?? kEducationCategories.first;
  late final AttachmentService _attachments;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _attachments = ref.read(attachmentServiceProvider);
  }

  @override
  void dispose() {
    if (!_saved && widget.existing == null) _attachments.removeAllFor(_tableName, _id);
    for (final c in [_title, _institution, _year, _grade, _serial, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    await ref.read(educationRepositoryProvider).save(
          id: _id,
          category: _category,
          title: _title.text.trim(),
          institution: _institution.text.trim(),
          year: _year.text.trim(),
          grade: _grade.text.trim(),
          serial: _serial.text.trim(),
          notes: _notes.text.trim(),
        );
    _saved = true;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: widget.existing == null ? 'Thêm bằng cấp / chứng chỉ' : 'Sửa bằng cấp / chứng chỉ',
      formKey: _key,
      onSave: _save,
      children: [
        dropdownField('Loại', _category, kEducationCategories, (v) => setState(() => _category = v)),
        textField(_title, 'Tên bằng / chứng chỉ', required: true),
        textField(_institution, 'Cơ sở cấp'),
        Row(children: [
          Expanded(child: textField(_year, 'Năm', keyboard: TextInputType.number)),
          const SizedBox(width: 12),
          Expanded(child: textField(_grade, 'Xếp loại / điểm')),
        ]),
        textField(_serial, 'Số hiệu / số vào sổ'),
        textField(_notes, 'Ghi chú', minLines: 2, maxLines: 4),
        AttachmentStrip(
          ownerTable: _tableName,
          ownerId: _id,
          allowPdf: true,
          label: 'Bản scan (ảnh / PDF)',
        ),
      ],
    );
  }
}
