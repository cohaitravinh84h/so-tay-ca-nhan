import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import '../../core/vietqr.dart';
import '../../data/services/attachment_service.dart';
import '../../data/repositories/qr_repository.dart';
import '../common/attachment_strip.dart';
import '../common/call_helpers.dart';
import '../common/widgets.dart';

const kQrKinds = ['Ngân hàng', 'Ví điện tử'];
const _tableName = 'qr_wallets';

final qrRepositoryProvider = Provider<QrRepository>((ref) => QrRepository(ref.watch(databaseProvider)));
final qrWalletsProvider = StreamProvider<List<QrWallet>>((ref) => ref.watch(qrRepositoryProvider).watch());

class QrPage extends ConsumerWidget {
  const QrPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(qrWalletsProvider);
    final masked = ref.watch(maskSensitiveProvider);
    final repo = ref.read(qrRepositoryProvider);
    return ModuleScaffold(
      title: 'Ví QR Thanh toán',
      showMaskToggle: true,
      fab: FloatingActionButton.extended(
        onPressed: () => showFormSheet(context, const _QrForm()),
        icon: const Icon(Icons.add),
        label: const Text('Thêm QR'),
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) => list.isEmpty
            ? const EmptyState('Chưa có tài khoản / ví nào.')
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final w = list[i];
                  return Dismissible(
                    key: ValueKey(w.id),
                    direction: DismissDirection.endToStart,
                    background: const SwipeDeleteBackground(),
                    onDismissed: (_) {
                      repo.softDelete(w.id);
                      showUndoSnack(context, 'Đã xóa ${w.bankName}', () => repo.restore(w.id));
                    },
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Icon(w.kind == 'Ngân hàng' ? Icons.account_balance : Icons.account_balance_wallet),
                            const SizedBox(width: 8),
                            Expanded(child: Text(w.bankName, style: Theme.of(context).textTheme.titleSmall)),
                            IconButton(
                              tooltip: 'Sửa',
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => showFormSheet(context, _QrForm(existing: w)),
                            ),
                          ]),
                          if (w.accountHolder.isNotEmpty) Text(w.accountHolder.toUpperCase()),
                          Row(children: [
                            Expanded(
                              child: Text(
                                displaySensitive(w.accountNumber, masked),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            if (w.accountNumber.isNotEmpty)
                              IconButton(
                                tooltip: 'Sao chép số tài khoản',
                                icon: const Icon(Icons.copy, size: 20),
                                onPressed: () => copyText(context, w.accountNumber, 'số tài khoản'),
                              ),
                          ]),
                          if (w.note.isNotEmpty) Text(w.note, style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.qr_code_2),
                            label: const Text('Hiện mã QR'),
                            onPressed: () => Navigator.of(context)
                                .push(MaterialPageRoute<void>(builder: (_) => QrFullScreenPage(wallet: w))),
                          ),
                        ]),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// QR phóng to toàn màn hình để người khác quét.
/// Ưu tiên ảnh QR do bạn tải lên; nếu không có và là ngân hàng thì tự sinh VietQR.
class QrFullScreenPage extends ConsumerWidget {
  const QrFullScreenPage({super.key, required this.wallet});
  final QrWallet wallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atts = ref.watch(attachmentsProvider((_tableName, wallet.id))).valueOrNull ?? const <Attachment>[];
    final images = atts.where((a) => a.mime != 'application/pdf').toList();
    Widget qr;
    String? hint;
    if (images.isNotEmpty) {
      qr = Image.file(File(images.first.filePath), fit: BoxFit.contain);
    } else if (wallet.kind == 'Ngân hàng' && wallet.bankBin.isNotEmpty && wallet.accountNumber.isNotEmpty) {
      qr = QrImageView(
        data: buildVietQr(bin: wallet.bankBin, account: wallet.accountNumber),
        version: QrVersions.auto,
        backgroundColor: Colors.white,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
      );
      hint = 'VietQR tự sinh từ số tài khoản. Hãy quét thử bằng app ngân hàng để kiểm tra.';
    } else {
      qr = const Padding(
        padding: EdgeInsets.all(24),
        child: Text('Chưa có mã QR. Hãy sửa mục này để tải ảnh QR lên (hoặc nhập mã ngân hàng + số tài khoản).',
            textAlign: TextAlign.center),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, foregroundColor: Colors.black, title: Text(wallet.bankName)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360, maxHeight: 360), child: qr),
              const SizedBox(height: 20),
              if (wallet.accountHolder.isNotEmpty)
                Text(wallet.accountHolder.toUpperCase(),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
              if (wallet.accountNumber.isNotEmpty)
                Text(wallet.accountNumber, style: const TextStyle(fontSize: 22, color: Colors.black)),
              if (hint != null) ...[
                const SizedBox(height: 12),
                Text(hint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _QrForm extends ConsumerStatefulWidget {
  const _QrForm({this.existing});
  final QrWallet? existing;
  @override
  ConsumerState<_QrForm> createState() => _QrFormState();
}

class _QrFormState extends ConsumerState<_QrForm> {
  final _key = GlobalKey<FormState>();
  late final String _id = widget.existing?.id ?? const Uuid().v4();
  late final _bankName = TextEditingController(text: widget.existing?.bankName ?? '');
  late final _bin = TextEditingController(text: widget.existing?.bankBin ?? '');
  late final _account = TextEditingController(text: widget.existing?.accountNumber ?? '');
  late final _holder = TextEditingController(text: widget.existing?.accountHolder ?? '');
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late String _kind = widget.existing?.kind ?? kQrKinds.first;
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
    for (final c in [_bankName, _bin, _account, _holder, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    await ref.read(qrRepositoryProvider).save(
          id: _id,
          kind: _kind,
          bankName: _bankName.text.trim(),
          bankBin: _kind == 'Ngân hàng' ? _bin.text.trim() : '',
          accountNumber: _account.text.trim(),
          accountHolder: _holder.text.trim(),
          note: _note.text.trim(),
        );
    _saved = true;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bank = _kind == 'Ngân hàng';
    return FormScaffold(
      title: widget.existing == null ? 'Thêm tài khoản / ví' : 'Sửa tài khoản / ví',
      formKey: _key,
      onSave: _save,
      children: [
        dropdownField('Loại', _kind, kQrKinds, (v) => setState(() => _kind = v)),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (bank)
            for (final e in kBanks.entries)
              ActionChip(
                label: Text(e.key),
                onPressed: () => setState(() {
                  _bankName.text = e.key;
                  _bin.text = e.value;
                }),
              )
          else
            for (final w in kWallets)
              ActionChip(label: Text(w), onPressed: () => setState(() => _bankName.text = w)),
        ]),
        textField(_bankName, bank ? 'Tên ngân hàng' : 'Tên ví', required: true),
        if (bank) textField(_bin, 'Mã BIN ngân hàng (VietQR)', keyboard: TextInputType.number),
        textField(_account, bank ? 'Số tài khoản' : 'Số điện thoại / mã ví', keyboard: TextInputType.number),
        textField(_holder, 'Chủ tài khoản'),
        textField(_note, 'Ghi chú', minLines: 1, maxLines: 3),
        AttachmentStrip(
          ownerTable: _tableName,
          ownerId: _id,
          label: bank ? 'Ảnh QR của bạn (tuỳ chọn, ưu tiên hơn VietQR tự sinh)' : 'Ảnh QR nhận tiền',
        ),
      ],
    );
  }
}
