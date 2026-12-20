import 'package:intl/intl.dart';

final _vnd = NumberFormat.decimalPattern('vi');
final _date = DateFormat('dd/MM/yyyy', 'vi');

String formatVnd(int amount) => '${_vnd.format(amount)} đ';
String formatDate(DateTime? d) => d == null ? '—' : _date.format(d);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Số ngày còn lại tới [d] (âm = đã quá hạn). null nếu không có ngày.
int? daysLeft(DateTime? d, {DateTime? now}) {
  if (d == null) return null;
  final today = dateOnly(now ?? DateTime.now());
  return dateOnly(d).difference(today).inDays;
}

/// Ngưỡng cảnh báo sắp hết hạn (ngày). Giai đoạn 2 sẽ đọc từ app_settings.
const kExpiryWarningDays = 60;

/// Nhận 'yyyy-MM-dd' (như prototype) hoặc rỗng.
DateTime? parseIsoDate(String? s) {
  if (s == null || s.trim().isEmpty) return null;
  return DateTime.tryParse(s.trim());
}

String maskNumber(String value) {
  if (value.isEmpty) return '';
  if (value.length <= 4) return '••••';
  return '•••• ${value.substring(value.length - 4)}';
}
