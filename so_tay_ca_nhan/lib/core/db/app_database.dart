import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Profiles,
  Projects,
  Journals,
  Schedules,
  Documents,
  Educations,
  TaxInsurances,
  QrWallets,
  Attachments,
  TrafficAlerts,
  CustomPins,
  SosContacts,
  EmergencyNumbers,
  NearbyCache,
  WeatherCache,
  AppSettings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());
  AppDatabase.forTesting(super.executor);

  /// Giai đoạn 2: thay bằng SQLCipher (khóa lấy từ KeyManager/Secure Storage).
  static QueryExecutor _open() => driftDatabase(name: 'so_tay_ca_nhan');

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seed();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seed() async {
    await batch((b) {
      b.insertAll(emergencyNumbers, [
        EmergencyNumbersCompanion.insert(
            id: 'sos-113', label: 'Cảnh sát phản ứng nhanh', number: '113', badge: const Value('An ninh')),
        EmergencyNumbersCompanion.insert(
            id: 'sos-114', label: 'PCCC & Cứu nạn cứu hộ', number: '114', badge: const Value('Cháy nổ')),
        EmergencyNumbersCompanion.insert(
            id: 'sos-115', label: 'Cấp cứu y tế', number: '115', badge: const Value('Y tế')),
        EmergencyNumbersCompanion.insert(
            id: 'sos-evn', label: 'Tổng đài EVNHCMC', number: '1900545454', badge: const Value('Điện lực')),
      ]);
      b.insert(
        profiles,
        ProfilesCompanion.insert(id: 'me'),
      );
      b.insert(
        projects,
        ProjectsCompanion.insert(id: 'default', name: 'Công việc'),
      );
    });
  }
}
