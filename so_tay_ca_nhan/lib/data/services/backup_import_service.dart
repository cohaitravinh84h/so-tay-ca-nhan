import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';

class ImportResult {
  ImportResult({
    required this.counts,
    required this.skippedImages,
  });
  final Map<String, int> counts;
  final int skippedImages;

  int get total => counts.values.fold(0, (a, b) => a + b);
}

/// Nhập file sao lưu JSON từ bản web prototype (khóa: journals, schedules, documents,
/// education, taxInsurance, qrWallets, trafficAlerts, personalSos, customPins, profile).
/// Dùng id gốc + insertOnConflictUpdate nên nhập lại nhiều lần không bị trùng.
/// Ảnh đính kèm (base64) chưa nhập ở giai đoạn 1 - sẽ lưu thành tệp mã hóa ở giai đoạn 2.
class BackupImportService {
  BackupImportService(this._db);
  final AppDatabase _db;

  static const _docTypeMap = {
    'CCCD / Định danh': 'CCCD',
    'Giấy phép lái xe': 'GPLX',
    'Bảo hiểm xe máy / ô tô': 'Bảo hiểm xe',
  };
  static const _taxCategoryMap = {'Thuế TNCN': 'TNCN'};

  String _s(dynamic v) => (v ?? '').toString();
  int _i(dynamic v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
  double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse(_s(v));
  String _id(dynamic v, String prefix, int index) {
    final s = _s(v);
    return s.isEmpty ? '$prefix-$index' : s;
  }

  String _projectId(String name) =>
      'proj-${base64Url.encode(utf8.encode(name.trim().toLowerCase())).replaceAll('=', '')}';

  Future<ImportResult> importJsonString(String raw) async {
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('File không đúng định dạng sao lưu Sổ Tay Cá Nhân.');
    }

    final counts = <String, int>{};
    var skippedImages = 0;
    List<Map<String, dynamic>> list(String key) => ((data[key] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();

    await _db.transaction(() async {
      // Profile
      final p = data['profile'];
      if (p is Map) {
        await (_db.update(_db.profiles)..where((t) => t.id.equals('me'))).write(
          ProfilesCompanion(
            fullName: Value(_s(p['fullName'])),
            title: Value(_s(p['title'])),
            organization: Value(_s(p['organization'])),
            dob: Value(parseIsoDate(_s(p['dob']))),
            phone: Value(_s(p['phone'])),
            email: Value(_s(p['email'])),
            address: Value(_s(p['address'])),
            bloodType: Value(_s(p['bloodType'])),
            emergencyContactName: Value(_s(p['emergencyContactName'])),
            emergencyContactPhone: Value(_s(p['emergencyContactPhone'])),
            bio: Value(_s(p['bio'])),
            updatedAt: Value(DateTime.now()),
          ),
        );
        counts['Profile'] = 1;
      }

      // Journals (category -> project)
      final journals = list('journals');
      for (var i = 0; i < journals.length; i++) {
        final j = journals[i];
        final cat = _s(j['category']).trim();
        var projectId = 'default';
        if (cat.isNotEmpty && cat != 'Công việc') {
          projectId = _projectId(cat);
          await _db.into(_db.projects).insertOnConflictUpdate(
              ProjectsCompanion.insert(id: projectId, name: cat));
        }
        await _db.into(_db.journals).insertOnConflictUpdate(JournalsCompanion.insert(
              id: _id(j['id'], 'j', i),
              date: parseIsoDate(_s(j['date'])) ?? DateTime.now(),
              title: _s(j['title']),
              content: Value(_s(j['content'])),
              status: Value(_s(j['status']).isEmpty ? 'Đang xử lý' : _s(j['status'])),
              projectId: Value(projectId),
            ));
      }
      counts['Nhật ký'] = journals.length;

      // Schedules
      final schedules = list('schedules');
      for (var i = 0; i < schedules.length; i++) {
        final s = schedules[i];
        await _db.into(_db.schedules).insertOnConflictUpdate(SchedulesCompanion.insert(
              id: _id(s['id'], 's', i),
              title: _s(s['title']),
              type: Value(_s(s['type']).isEmpty ? 'Họp' : _s(s['type'])),
              date: parseIsoDate(_s(s['date'])) ?? DateTime.now(),
              time: Value(_s(s['time'])),
              location: Value(_s(s['location'])),
              transport: Value(_s(s['transport'])),
              budgetVnd: Value(_i(s['budget'])),
              status: Value(_s(s['status']).isEmpty ? 'Sắp tới' : _s(s['status'])),
              notes: Value(_s(s['notes'])),
            ));
      }
      counts['Lịch'] = schedules.length;

      // Documents
      final docs = list('documents');
      for (var i = 0; i < docs.length; i++) {
        final d = docs[i];
        if (_s(d['image']).isNotEmpty) skippedImages++;
        final type = _s(d['type']);
        await _db.into(_db.documents).insertOnConflictUpdate(DocumentsCompanion.insert(
              id: _id(d['id'], 'd', i),
              type: _docTypeMap[type] ?? type,
              number: Value(_s(d['number'])),
              issuer: Value(_s(d['issuer'])),
              issueDate: Value(parseIsoDate(_s(d['issueDate']))),
              expiryDate: Value(parseIsoDate(_s(d['expiryDate']))),
              notes: Value(_s(d['notes'])),
            ));
      }
      counts['Giấy tờ'] = docs.length;

      // Education
      final edu = list('education');
      for (var i = 0; i < edu.length; i++) {
        final e = edu[i];
        if (_s(e['image']).isNotEmpty) skippedImages++;
        await _db.into(_db.educations).insertOnConflictUpdate(EducationsCompanion.insert(
              id: _id(e['id'], 'e', i),
              category: _s(e['category']),
              title: _s(e['title']),
              institution: Value(_s(e['institution'])),
              year: Value(_s(e['year'])),
              grade: Value(_s(e['grade'])),
              serial: Value(_s(e['serial'])),
              notes: Value(_s(e['notes'])),
            ));
      }
      counts['Bằng cấp'] = edu.length;

      // Tax & insurance
      final tax = list('taxInsurance');
      for (var i = 0; i < tax.length; i++) {
        final t = tax[i];
        final cat = _s(t['category']);
        await _db.into(_db.taxInsurances).insertOnConflictUpdate(TaxInsurancesCompanion.insert(
              id: _id(t['id'], 't', i),
              category: _taxCategoryMap[cat] ?? cat,
              title: _s(t['title']),
              code: Value(_s(t['code'])),
              provider: Value(_s(t['provider'])),
              renewalDate: Value(parseIsoDate(_s(t['renewalDate']))),
              notes: Value(_s(t['notes'])),
            ));
      }
      counts['Thuế & BH'] = tax.length;

      // QR wallets
      final qr = list('qrWallets');
      for (var i = 0; i < qr.length; i++) {
        final q = qr[i];
        if (_s(q['image']).isNotEmpty) skippedImages++;
        await _db.into(_db.qrWallets).insertOnConflictUpdate(QrWalletsCompanion.insert(
              id: _id(q['id'], 'q', i),
              kind: _s(q['kind']),
              bankName: _s(q['bankName']),
              accountNumber: Value(_s(q['accountNumber'])),
              accountHolder: Value(_s(q['accountHolder'])),
              note: Value(_s(q['note'])),
            ));
      }
      counts['Ví QR'] = qr.length;

      // Traffic alerts
      final tr = list('trafficAlerts');
      for (var i = 0; i < tr.length; i++) {
        final a = tr[i];
        await _db.into(_db.trafficAlerts).insertOnConflictUpdate(TrafficAlertsCompanion.insert(
              id: _id(a['id'], 'tr', i),
              road: _s(a['road']),
              severity: _s(a['severity']),
              status: Value(_s(a['status']).isEmpty ? 'Đang theo dõi' : _s(a['status'])),
              note: Value(_s(a['note'])),
              lat: Value(_d(a['lat'])),
              lng: Value(_d(a['lng'])),
            ));
      }
      counts['Giao thông'] = tr.length;

      // Personal SOS
      final sos = list('personalSos');
      for (var i = 0; i < sos.length; i++) {
        final s = sos[i];
        await _db.into(_db.sosContacts).insertOnConflictUpdate(SosContactsCompanion.insert(
              id: _id(s['id'], 'sos', i),
              name: _s(s['name']),
              phone: _s(s['phone']),
              relation: Value(_s(s['note'])), // prototype dùng trường 'note'
              sortOrder: Value(i),
            ));
      }
      counts['SOS cá nhân'] = sos.length;

      // Custom pins
      final pins = list('customPins');
      for (var i = 0; i < pins.length; i++) {
        final c = pins[i];
        final lat = _d(c['lat']);
        final lng = _d(c['lng']);
        if (lat == null || lng == null) continue;
        await _db.into(_db.customPins).insertOnConflictUpdate(CustomPinsCompanion.insert(
              id: _id(c['id'], 'pin', i),
              label: _s(c['label']).isEmpty ? _s(c['name']) : _s(c['label']),
              lat: lat,
              lng: lng,
              note: Value(_s(c['note'])),
            ));
      }
      counts['Điểm ghim'] = pins.length;
    });

    return ImportResult(counts: counts, skippedImages: skippedImages);
  }
}
