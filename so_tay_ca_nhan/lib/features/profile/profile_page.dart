import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import '../../data/repositories/profile_repository.dart';
import '../common/widgets.dart';
import 'profile_card_pdf.dart';

const kBloodTypes = ['—', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(databaseProvider)));
final profileProvider = StreamProvider<Profile?>((ref) => ref.watch(profileRepositoryProvider).watch());

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return ModuleScaffold(
      title: 'Profile cá nhân',
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (p) => p == null ? const EmptyState('Không tìm thấy hồ sơ.') : _ProfileForm(profile: p),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});
  final Profile profile;
  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _title = TextEditingController(text: widget.profile.title);
  late final _org = TextEditingController(text: widget.profile.organization);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _email = TextEditingController(text: widget.profile.email);
  late final _address = TextEditingController(text: widget.profile.address);
  late final _ecName = TextEditingController(text: widget.profile.emergencyContactName);
  late final _ecPhone = TextEditingController(text: widget.profile.emergencyContactPhone);
  late final _bio = TextEditingController(text: widget.profile.bio);
  late DateTime? _dob = widget.profile.dob;
  late String _blood = widget.profile.bloodType.isEmpty ? '—' : widget.profile.bloodType;

  @override
  void dispose() {
    for (final c in [_name, _title, _org, _phone, _email, _address, _ecName, _ecPhone, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool quiet = false}) async {
    await ref.read(profileRepositoryProvider).save(
          fullName: _name.text.trim(),
          title: _title.text.trim(),
          organization: _org.text.trim(),
          dob: _dob,
          phone: _phone.text.trim(),
          email: _email.text.trim(),
          address: _address.text.trim(),
          bloodType: _blood == '—' ? '' : _blood,
          emergencyContactName: _ecName.text.trim(),
          emergencyContactPhone: _ecPhone.text.trim(),
          bio: _bio.text.trim(),
        );
    if (!quiet && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu hồ sơ')));
    }
  }

  Future<void> _print() async {
    await _save(quiet: true);
    final p = await ref.read(profileRepositoryProvider).watch().first;
    if (p == null) return;
    try {
      await printProfileCard(p);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không xuất được thẻ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _key,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final w in [
            textField(_name, 'Họ và tên'),
            textField(_title, 'Chức danh'),
            textField(_org, 'Đơn vị / tổ chức'),
            DateFieldButton(label: 'Ngày sinh', value: _dob, onChanged: (d) => setState(() => _dob = d)),
            textField(_phone, 'Số điện thoại', keyboard: TextInputType.phone),
            textField(_email, 'Email', keyboard: TextInputType.emailAddress),
            textField(_address, 'Địa chỉ', minLines: 1, maxLines: 3),
            dropdownField('Nhóm máu', _blood, kBloodTypes, (v) => setState(() => _blood = v)),
            textField(_ecName, 'Người liên hệ khẩn cấp'),
            textField(_ecPhone, 'SĐT liên hệ khẩn cấp', keyboard: TextInputType.phone),
            textField(_bio, 'Giới thiệu', minLines: 2, maxLines: 5),
          ]) ...[w, const SizedBox(height: 12)],
          const SizedBox(height: 4),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Lưu hồ sơ'))),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _print,
                icon: const Icon(Icons.print),
                label: const Text('Xuất / in thẻ'),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
