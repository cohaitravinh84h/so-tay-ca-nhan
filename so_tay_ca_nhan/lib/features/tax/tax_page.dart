import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../data/repositories/tax_repository.dart';
import '../common/call_helpers.dart';
import '../common/widgets.dart';

const kTaxCategories = ['TNCN', 'BHXH', 'BHYT', 'Sức khỏe', 'Nhân thọ'];

final taxRepositoryProvider = Provider<TaxRepository>((ref) => TaxRepository(ref.watch(databaseProvider)));
final taxFilterProvider = StateProvider<String?>((ref) => null);
final taxItemsProvider = StreamProvider<List<TaxInsurance>>(
    (ref) => ref.watch(taxRepositoryProvider).watch(category: ref.watch(taxFilterProvider)));

class TaxPage extends ConsumerWidget {
  const TaxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(taxItemsProvider);
    final masked = ref.watch(maskSensitiveProvider);
    final repo = ref.read(taxRepositoryProvider);
    return ModuleScaffold(
      title: 'Thuế & Bảo hiểm',
      showMaskToggle: true,
      fab: FloatingActionButton.extended(
        onPressed: () => showFormSheet(context, const _TaxForm()),
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
      body: Column(children: [
        const SizedBox(height: 8),
        FilterChips(
          options: kTaxCategories,
          selected: ref.watch(taxFilterProvider),
          onSelected: (v) => ref.read(taxFilterProvider.notifier).state = v,
        ),
        Expanded(
          child: items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Lỗi: $e')),
            data: (list) => list.isEmpty
                ? const EmptyState('Chưa có mục thuế / bảo hiểm nào.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final t = list[i];
                      return Dismissible(
                        key: ValueKey(t.id),
                        direction: DismissDirection.endToStart,
                        background: const SwipeDeleteBackground(),
                        onDismissed: (_) {
                          repo.softDelete(t.id);
                          showUndoSnack(context, 'Đã xóa "${t.title}"', () => repo.restore(t.id));
                        },
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => showFormSheet(context, _TaxForm(existing: t)),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Text(t.category, style: Theme.of(context).textTheme.labelMedium),
                                  const Spacer(),
                                  ExpiryBadge(date: t.renewalDate),
                                ]),
                                const SizedBox(height: 4),
                                Text(t.title, style: Theme.of(context).textTheme.titleSmall),
                                Row(children: [
                                  Expanded(child: Text('Mã: ${displaySensitive(t.code, masked)}')),
                                  if (t.code.isNotEmpty)
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Sao chép mã',
                                      icon: const Icon(Icons.copy, size: 18),
                                      onPressed: () => copyText(context, t.code, 'mã ${t.category}'),
                                    ),
                                ]),
                                if (t.provider.isNotEmpty)
                                  Text(t.provider, style: Theme.of(context).textTheme.bodySmall),
                                if (t.initialClinic.isNotEmpty)
                                  Text('Nơi ĐK KCB ban đầu: ${t.initialClinic}',
                                      style: Theme.of(context).textTheme.bodySmall),
                                if (t.renewalDate != null)
                                  Text('Hạn / tái tục: ${formatDate(t.renewalDate)}',
                                      style: Theme.of(context).textTheme.bodySmall),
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

class _TaxForm extends ConsumerStatefulWidget {
  const _TaxForm({this.existing});
  final TaxInsurance? existing;
  @override
  ConsumerState<_TaxForm> createState() => _TaxFormState();
}

class _TaxFormState extends ConsumerState<_TaxForm> {
  final _key = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _code = TextEditingController(text: widget.existing?.code ?? '');
  late final _provider = TextEditingController(text: widget.existing?.provider ?? '');
  late final _clinic = TextEditingController(text: widget.existing?.initialClinic ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _category = widget.existing?.category ?? kTaxCategories.first;
  late DateTime? _renewal = widget.existing?.renewalDate;

  @override
  void dispose() {
    for (final c in [_title, _code, _provider, _clinic, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    await ref.read(taxRepositoryProvider).save(
          id: widget.existing?.id,
          category: _category,
          title: _title.text.trim(),
          code: _code.text.trim(),
          provider: _provider.text.trim(),
          initialClinic: _category == 'BHYT' ? _clinic.text.trim() : '',
          renewalDate: _renewal,
          notes: _notes.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: widget.existing == null ? 'Thêm thuế / bảo hiểm' : 'Sửa thuế / bảo hiểm',
      formKey: _key,
      onSave: _save,
      children: [
        dropdownField('Loại', _category, kTaxCategories, (v) => setState(() => _category = v)),
        textField(_title, 'Tên mục', required: true),
        textField(_code, _category == 'TNCN' ? 'Mã số thuế' : 'Mã số / số thẻ / số hợp đồng',
            keyboard: TextInputType.visiblePassword),
        textField(_provider, 'Cơ quan / công ty cung cấp'),
        if (_category == 'BHYT') textField(_clinic, 'Nơi đăng ký KCB ban đầu'),
        DateFieldButton(
            label: 'Hạn / ngày tái tục', value: _renewal, onChanged: (d) => setState(() => _renewal = d)),
        textField(_notes, 'Ghi chú', minLines: 2, maxLines: 4),
      ],
    );
  }
}
