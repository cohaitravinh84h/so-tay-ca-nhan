import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';

/// Khung trang phân hệ: tiêu đề, nút quay lại menu "Thêm", (tuỳ chọn) nút che/hiện số.
class ModuleScaffold extends StatelessWidget {
  const ModuleScaffold({
    super.key,
    required this.title,
    required this.body,
    this.fab,
    this.showMaskToggle = false,
    this.actions = const [],
  });
  final String title;
  final Widget body;
  final Widget? fab;
  final bool showMaskToggle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/more')),
        title: Text(title),
        actions: [...actions, if (showMaskToggle) const MaskToggleButton()],
      ),
      floatingActionButton: fab,
      body: body,
    );
  }
}

class MaskToggleButton extends ConsumerWidget {
  const MaskToggleButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final masked = ref.watch(maskSensitiveProvider);
    return IconButton(
      tooltip: masked ? 'Hiện số' : 'Che số',
      icon: Icon(masked ? Icons.visibility_off : Icons.visibility),
      onPressed: () => ref.read(maskSensitiveProvider.notifier).state = !masked,
    );
  }
}

/// Hiển thị số nhạy cảm theo trạng thái che/hiện.
String displaySensitive(String value, bool masked) {
  if (value.isEmpty) return '— chưa nhập —';
  return masked ? maskNumber(value) : value;
}

Future<T?> showFormSheet<T>(BuildContext context, Widget form) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => form,
    );

class FormScaffold extends StatelessWidget {
  const FormScaffold({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.onSave,
  });
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final c in children) ...[c, const SizedBox(height: 12)],
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
                const SizedBox(width: 8),
                FilledButton(onPressed: onSave, child: const Text('Lưu')),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

Widget textField(
  TextEditingController c,
  String label, {
  bool required = false,
  TextInputType? keyboard,
  int minLines = 1,
  int maxLines = 1,
}) =>
    TextFormField(
      controller: c,
      keyboardType: keyboard,
      minLines: minLines,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: required ? '$label *' : label, alignLabelWithHint: maxLines > 1),
      validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null : null,
    );

Widget dropdownField(String label, String value, List<String> items, ValueChanged<String> onChanged) =>
    DropdownButtonFormField<String>(
      value: items.contains(value) ? value : null,
      decoration: InputDecoration(labelText: label),
      items: [for (final s in items) DropdownMenuItem(value: s, child: Text(s))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );

class DateFieldButton extends StatelessWidget {
  const DateFieldButton({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today, size: 18),
          label: Align(
            alignment: Alignment.centerLeft,
            child: Text('$label: ${formatDate(value)}', overflow: TextOverflow.ellipsis),
          ),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              firstDate: DateTime(1940),
              lastDate: DateTime(2100),
              locale: const Locale('vi'),
            );
            if (picked != null) onChanged(picked);
          },
        ),
      ),
      if (value != null)
        IconButton(tooltip: 'Xóa ngày', icon: const Icon(Icons.clear), onPressed: () => onChanged(null)),
    ]);
  }
}

/// Nhãn "Còn X ngày / Quá hạn X ngày" có màu theo mức độ.
class ExpiryBadge extends StatelessWidget {
  const ExpiryBadge({super.key, required this.date});
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final left = daysLeft(date);
    if (left == null) return const SizedBox.shrink();
    final (text, color) = left < 0
        ? ('Quá hạn ${-left} ngày', AppColors.sos)
        : left <= kExpiryWarningDays
            ? ('Còn $left ngày', AppColors.warn)
            : ('Còn $left ngày', AppColors.ok);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

class SwipeDeleteBackground extends StatelessWidget {
  const SwipeDeleteBackground({super.key});
  @override
  Widget build(BuildContext context) => Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppColors.sos, borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.delete, color: Colors.white),
      );
}

void showUndoSnack(BuildContext context, String message, VoidCallback onUndo) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(message),
      action: SnackBarAction(label: 'Hoàn tác', onPressed: onUndo),
    ));
}

class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.options, required this.selected, required this.onSelected});
  final List<String> options;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        ChoiceChip(label: const Text('Tất cả'), selected: selected == null, onSelected: (_) => onSelected(null)),
        for (final o in options) ...[
          const SizedBox(width: 8),
          ChoiceChip(label: Text(o), selected: selected == o, onSelected: (_) => onSelected(o)),
        ],
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(padding: const EdgeInsets.all(32), child: Text(message, textAlign: TextAlign.center)),
      );
}
