import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';

class ExpiryItem {
  ExpiryItem(this.title, this.kind, this.date, this.days);
  final String title;
  final String kind; // 'Giấy tờ' | 'Bảo hiểm'
  final DateTime date;
  final int days; // âm = đã quá hạn
}

final activeJournalsCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final q = db.select(db.journals)
    ..where((t) => t.deletedAt.isNull() & t.status.equals('Hoàn thành').not());
  return q.watch().map((r) => r.length);
});

final upcomingSchedulesProvider = StreamProvider<List<Schedule>>((ref) {
  final db = ref.watch(databaseProvider);
  final today = dateOnly(DateTime.now());
  final q = db.select(db.schedules)
    ..where((t) =>
        t.deletedAt.isNull() & t.status.equals('Sắp tới') & t.date.isBiggerOrEqualValue(today))
    ..orderBy([(t) => OrderingTerm.asc(t.date), (t) => OrderingTerm.asc(t.time)])
    ..limit(5);
  return q.watch();
});

final _docsWithExpiryProvider = StreamProvider<List<Document>>((ref) {
  final db = ref.watch(databaseProvider);
  final q = db.select(db.documents)
    ..where((t) => t.deletedAt.isNull() & t.expiryDate.isNotNull());
  return q.watch();
});

final _taxWithRenewalProvider = StreamProvider<List<TaxInsurance>>((ref) {
  final db = ref.watch(databaseProvider);
  final q = db.select(db.taxInsurances)
    ..where((t) => t.deletedAt.isNull() & t.renewalDate.isNotNull());
  return q.watch();
});

/// Giấy tờ / bảo hiểm còn ≤ 60 ngày (hoặc đã quá hạn), gần hạn nhất lên đầu.
final expiringItemsProvider = Provider<List<ExpiryItem>>((ref) {
  final docs = ref.watch(_docsWithExpiryProvider).valueOrNull ?? const <Document>[];
  final tax = ref.watch(_taxWithRenewalProvider).valueOrNull ?? const <TaxInsurance>[];
  final items = <ExpiryItem>[];
  for (final d in docs) {
    final left = daysLeft(d.expiryDate);
    if (left != null && left <= kExpiryWarningDays) {
      items.add(ExpiryItem(d.type, 'Giấy tờ', d.expiryDate!, left));
    }
  }
  for (final t in tax) {
    final left = daysLeft(t.renewalDate);
    if (left != null && left <= kExpiryWarningDays) {
      items.add(ExpiryItem(t.title, 'Bảo hiểm', t.renewalDate!, left));
    }
  }
  items.sort((a, b) => a.days.compareTo(b.days));
  return items;
});

final openTrafficAlertsProvider = StreamProvider<List<TrafficAlert>>((ref) {
  final db = ref.watch(databaseProvider);
  final q = db.select(db.trafficAlerts)
    ..where((t) => t.deletedAt.isNull() & t.status.equals('Đã thông thoáng').not())
    ..orderBy([(t) => OrderingTerm.desc(t.reportedAt)]);
  return q.watch();
});

final emergencyNumbersProvider = StreamProvider<List<EmergencyNumber>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.emergencyNumbers).watch();
});
