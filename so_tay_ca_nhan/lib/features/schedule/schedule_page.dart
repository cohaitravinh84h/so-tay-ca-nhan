import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/repositories/schedule_repository.dart';
import '../common/widgets.dart';

const kScheduleTypes = ['Họp', 'Công tác'];
const kScheduleStatuses = ['Sắp tới', 'Đã xong', 'Hủy'];

final scheduleRepositoryProvider =
    Provider<ScheduleRepository>((ref) => ScheduleRepository(ref.watch(databaseProvider)));
final scheduleTypeFilterProvider = StateProvider<String?>((ref) => null);
final schedulesProvider = StreamProvider<List<Schedule>>((ref) =>
    ref.watch(scheduleRepositoryProvider).watch(type: ref.watch(scheduleTypeFilterProvider)));

class SchedulePage extends ConsumerWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(schedulesProvider);
    final repo = ref.read(scheduleRepositoryProvider);
    return ModuleScaffold(
      title: 'Lịch làm việc & Công tác',
      fab: FloatingActionButton.extended(
        onPressed: () => showFormSheet(context, const _ScheduleForm()),
        icon: const Icon(Icons.add),
        label: const Text('Thêm lịch'),
      ),
      body: Column(children: [
        const SizedBox(height: 8),
        FilterChips(
          options: kScheduleTypes,
          selected: ref.watch(scheduleTypeFilterProvider),
          onSelected: (v) => ref.read(scheduleTypeFilterProvider.notifier).state = v,
        ),
        Expanded(
          child: items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Lỗi: $e')),
            data: (list) => list.isEmpty
                ? const EmptyState('Chưa có lịch nào.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final s = list[i];
                      return Dismissible(
                        key: ValueKey(s.id),
                        direction: DismissDirection.endToStart,
                        background: const SwipeDeleteBackground(),
                        onDismissed: (_) {
                          repo.softDelete(s.id);
                          showUndoSnack(context, 'Đã xóa "${s.title}"', () => repo.restore(s.id));
                        },
                        child: _ScheduleCard(s),
                      );
                    },
                  ),
          ),
        ),
      ]),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard(this.s);
  final Schedule s;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trip = s.type == 'Công tác';
    final statusColor = switch (s.status) {
      'Đã xong' => AppColors.ok,
      'Hủy' => Colors.grey,
      _ => theme.colorScheme.primary,
    };
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showFormSheet(context, _ScheduleForm(existing: s)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(trip ? Icons.flight_takeoff : Icons.groups, size: 18),
              const SizedBox(width: 6),
              Text(s.type, style: theme.textTheme.labelMedium),
              const Spacer(),
              Text(s.status, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor)),
            ]),
            const SizedBox(height: 6),
            Text(s.title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text('${formatDate(s.date)}${s.time.isEmpty ? '' : ' • ${s.time}'}', style: theme.textTheme.bodySmall),
            if (s.location.isNotEmpty) Text('📍 ${s.location}', style: theme.textTheme.bodySmall),
            if (s.transport.isNotEmpty || s.budgetVnd > 0)
              Text(
                [if (s.transport.isNotEmpty) '🚗 ${s.transport}', if (s.budgetVnd > 0) '💰 ${formatVnd(s.budgetVnd)}']
                    .join('   '),
                style: theme.textTheme.bodySmall,
              ),
            if (s.notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(s.notes, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
            ],
          ]),
        ),
      ),
    );
  }
}

class _ScheduleForm extends ConsumerStatefulWidget {
  const _ScheduleForm({this.existing});
  final Schedule? existing;
  @override
  ConsumerState<_ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends ConsumerState<_ScheduleForm> {
  final _key = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _location = TextEditingController(text: widget.existing?.location ?? '');
  late final _transport = TextEditingController(text: widget.existing?.transport ?? '');
  late final _budget =
      TextEditingController(text: (widget.existing?.budgetVnd ?? 0) == 0 ? '' : '${widget.existing!.budgetVnd}');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _type = widget.existing?.type ?? kScheduleTypes.first;
  late String _status = widget.existing?.status ?? kScheduleStatuses.first;
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late String _time = widget.existing?.time ?? '';

  @override
  void dispose() {
    for (final c in [_title, _location, _transport, _budget, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = _time.split(':');
    final initial = parts.length == 2
        ? TimeOfDay(hour: int.tryParse(parts[0]) ?? 8, minute: int.tryParse(parts[1]) ?? 0)
        : const TimeOfDay(hour: 8, minute: 0);
    final t = await showTimePicker(context: context, initialTime: initial);
    if (t != null) {
      setState(() => _time = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    await ref.read(scheduleRepositoryProvider).save(
          id: widget.existing?.id,
          title: _title.text.trim(),
          type: _type,
          date: _date,
          time: _time,
          location: _location.text.trim(),
          transport: _transport.text.trim(),
          budgetVnd: int.tryParse(_budget.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
          status: _status,
          notes: _notes.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: widget.existing == null ? 'Thêm lịch' : 'Sửa lịch',
      formKey: _key,
      onSave: _save,
      children: [
        textField(_title, 'Tiêu đề', required: true),
        Row(children: [
          Expanded(child: dropdownField('Loại', _type, kScheduleTypes, (v) => setState(() => _type = v))),
          const SizedBox(width: 12),
          Expanded(child: dropdownField('Trạng thái', _status, kScheduleStatuses, (v) => setState(() => _status = v))),
        ]),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(formatDate(_date)),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  locale: const Locale('vi'),
                );
                if (d != null) setState(() => _date = d);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(_time.isEmpty ? 'Chọn giờ' : _time),
              onPressed: _pickTime,
            ),
          ),
        ]),
        textField(_location, 'Địa điểm'),
        if (_type == 'Công tác') ...[
          textField(_transport, 'Phương tiện'),
          textField(_budget, 'Dự toán chi phí (VNĐ)', keyboard: TextInputType.number),
        ],
        textField(_notes, 'Ghi chú', minLines: 2, maxLines: 5),
      ],
    );
  }
}
