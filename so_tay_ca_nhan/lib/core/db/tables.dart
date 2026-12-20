import 'package:drift/drift.dart';

/// Cột dùng chung: id UUID, mốc thời gian, xóa mềm (phục vụ đồng bộ sau này).
mixin BaseColumns on Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// NOTE (Giai đoạn 2): các cột đánh dấu 🔒 hiện lưu chữ thường; sẽ được
// repository mã hóa AES-GCM trước khi ghi, và cả DB chuyển sang SQLCipher.

/// Hồ sơ cá nhân - luôn 1 dòng, id = 'me'.
class Profiles extends Table with BaseColumns {
  TextColumn get fullName => text().withDefault(const Constant(''))();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get organization => text().withDefault(const Constant(''))();
  DateTimeColumn get dob => dateTime().nullable()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get bloodType => text().withDefault(const Constant(''))();
  TextColumn get emergencyContactName => text().withDefault(const Constant(''))();
  TextColumn get emergencyContactPhone => text().withDefault(const Constant(''))(); // 🔒
  TextColumn get bio => text().withDefault(const Constant(''))();
}

class Projects extends Table with BaseColumns {
  TextColumn get name => text()();
  IntColumn get color => integer().withDefault(const Constant(0xFF4F46E5))();
}

class Journals extends Table with BaseColumns {
  DateTimeColumn get date => dateTime()();
  TextColumn get projectId => text().nullable().references(Projects, #id)();
  TextColumn get title => text()();
  TextColumn get content => text().withDefault(const Constant(''))();
  // 'Đang xử lý' | 'Hoàn thành' | 'Cần theo dõi'
  TextColumn get status => text().withDefault(const Constant('Đang xử lý'))();
}

class Schedules extends Table with BaseColumns {
  TextColumn get title => text()();
  TextColumn get type => text().withDefault(const Constant('Họp'))(); // Họp | Công tác
  DateTimeColumn get date => dateTime()();
  TextColumn get time => text().withDefault(const Constant(''))(); // 'HH:mm'
  TextColumn get location => text().withDefault(const Constant(''))();
  TextColumn get transport => text().withDefault(const Constant(''))();
  IntColumn get budgetVnd => integer().withDefault(const Constant(0))();
  // 'Sắp tới' | 'Đã xong' | 'Hủy'
  TextColumn get status => text().withDefault(const Constant('Sắp tới'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class Documents extends Table with BaseColumns {
  // CCCD | Hộ chiếu | GPLX | Đăng ký xe | Bảo hiểm xe
  TextColumn get type => text()();
  TextColumn get number => text().withDefault(const Constant(''))(); // 🔒
  TextColumn get issuer => text().withDefault(const Constant(''))();
  DateTimeColumn get issueDate => dateTime().nullable()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class Educations extends Table with BaseColumns {
  // Bằng cấp | Bảng điểm | Ngoại ngữ | Nghề nghiệp
  TextColumn get category => text()();
  TextColumn get title => text()();
  TextColumn get institution => text().withDefault(const Constant(''))();
  TextColumn get year => text().withDefault(const Constant(''))();
  TextColumn get grade => text().withDefault(const Constant(''))();
  TextColumn get serial => text().withDefault(const Constant(''))(); // 🔒
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class TaxInsurances extends Table with BaseColumns {
  // TNCN | BHXH | BHYT | Sức khỏe | Nhân thọ
  TextColumn get category => text()();
  TextColumn get title => text()();
  TextColumn get code => text().withDefault(const Constant(''))(); // 🔒
  TextColumn get provider => text().withDefault(const Constant(''))();
  TextColumn get initialClinic => text().withDefault(const Constant(''))();
  DateTimeColumn get renewalDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class QrWallets extends Table with BaseColumns {
  TextColumn get kind => text()(); // Ngân hàng | Ví điện tử
  TextColumn get bankName => text()();
  TextColumn get bankBin => text().withDefault(const Constant(''))();
  TextColumn get accountNumber => text().withDefault(const Constant(''))(); // 🔒
  TextColumn get accountHolder => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get qrPayload => text().withDefault(const Constant(''))(); // 🔒
}

/// Tệp đính kèm dùng chung (ảnh giấy tờ, bảng điểm, QR) - tệp được mã hóa ở GĐ2.
class Attachments extends Table with BaseColumns {
  TextColumn get ownerTable => text()();
  TextColumn get ownerId => text()();
  TextColumn get side => text().withDefault(const Constant('front'))(); // front|back|page
  TextColumn get mime => text()();
  TextColumn get filePath => text()();
  TextColumn get nonce => text().withDefault(const Constant(''))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  TextColumn get checksum => text().withDefault(const Constant(''))();
}

class TrafficAlerts extends Table with BaseColumns {
  TextColumn get road => text()();
  // Kẹt xe nặng | Đông chậm | Tai nạn / Va chạm | Ngập nước | Cảnh báo mưa
  TextColumn get severity => text()();
  // 'Đang theo dõi' | 'Đã thông thoáng'
  TextColumn get status => text().withDefault(const Constant('Đang theo dõi'))();
  TextColumn get note => text().withDefault(const Constant(''))();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  DateTimeColumn get reportedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get expiresAt => dateTime().nullable()();
}

class CustomPins extends Table with BaseColumns {
  TextColumn get label => text()();
  TextColumn get category => text().withDefault(const Constant(''))();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

class SosContacts extends Table with BaseColumns {
  TextColumn get name => text()();
  TextColumn get phone => text()(); // 🔒
  TextColumn get relation => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
}

/// Số khẩn cấp quốc gia - seed sẵn, chỉ đọc.
class EmergencyNumbers extends Table {
  TextColumn get id => text()();
  TextColumn get label => text()();
  TextColumn get number => text()();
  TextColumn get badge => text().withDefault(const Constant(''))();
  TextColumn get scope => text().withDefault(const Constant('national'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tiện ích/công an/bệnh viện gần (từ Overpass) - cache để dùng offline.
@DataClassName('NearbyCacheRow')
class NearbyCache extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()(); // hospital | police | fuel | atm | supermarket
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  DateTimeColumn get fetchedAt => dateTime()();
  RealColumn get queryLat => real()();
  RealColumn get queryLng => real()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WeatherCacheRow')
class WeatherCache extends Table {
  TextColumn get id => text()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  DateTimeColumn get fetchedAt => dateTime()();
  TextColumn get payloadJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
