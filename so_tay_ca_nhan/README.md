# Sổ Tay Cá Nhân & Trợ Lý Di Chuyển (Flutter)

Giai đoạn 1 (MVP) đã đủ: Tổng quan, Nhật ký, Lịch & Công tác, Profile (xuất/in thẻ PDF), Giấy tờ (ảnh mặt
trước/sau, che/hiện số, cảnh báo hạn), Bằng cấp & Học bạ (ảnh/PDF), Thuế & Bảo hiểm, Ví QR (VietQR tự sinh
hoặc ảnh QR tải lên, phóng to toàn màn hình, sao chép STK), SOS quốc gia, nhập sao lưu JSON từ bản web cũ.
Bản đồ/Thời tiết là trang giữ chỗ cho Giai đoạn 3.

> Mã nguồn này được viết mà chưa chạy thử trên máy có Flutter SDK, nên lần chạy đầu có thể phải
> sửa vài lỗi nhỏ về phiên bản gói hoặc cú pháp. Gửi lại thông báo lỗi nếu gặp.

## Khởi chạy (làm một lần)

```bash
# 1. Cài Flutter >= 3.27 (Dart >= 3.6): https://docs.flutter.dev/get-started/install
# 2. Trong thư mục này, sinh thư mục android/ và ios/:
flutter create --platforms=android,ios --org vn.cohai --project-name so_tay_ca_nhan .
# 3. Cài gói và sinh mã Drift (tạo app_database.g.dart):
flutter pub get
dart run build_runner build --delete-conflicting-outputs
# 4. Chạy:
flutter run
```

## Cấu hình nền tảng

**Android** (`android/app/src/main/AndroidManifest.xml`), thêm trong `<manifest>`:
```xml
<queries>
  <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>
</queries>
```
**iOS** (`ios/Runner/Info.plist`), thêm:
```xml
<key>LSApplicationQueriesSchemes</key><array><string>tel</string></array>
```
**iOS** thêm quyền camera/ảnh (cho chụp giấy tờ, QR) trong `Info.plist`:
```xml
<key>NSCameraUsageDescription</key><string>Chụp ảnh giấy tờ, mã QR để lưu vào sổ tay</string>
<key>NSPhotoLibraryUsageDescription</key><string>Chọn ảnh giấy tờ, mã QR từ thư viện</string>
```
(Giai đoạn 2-3 sẽ thêm quyền sinh trắc học và vị trí.)

## Lưu ý
- Ảnh/PDF đính kèm hiện lưu thành tệp trong thư mục riêng của app, **chưa mã hóa** (Giai đoạn 2).
- VietQR tự sinh dùng mã BIN ngân hàng có sẵn trong `lib/core/vietqr.dart`; hãy quét thử bằng app
  ngân hàng và đối chiếu BIN trước khi dùng thật. Ví điện tử (MoMo, ZaloPay...) dùng ảnh QR bạn tải lên.
- Xuất thẻ hồ sơ PDF cần mạng ở lần đầu để tải font Noto Sans (hiển thị tiếng Việt).

## Cấu trúc

```
lib/
├─ core/        theme, router, format (VNĐ, ngày, tính hạn), providers
│  └─ db/       tables.dart (schema), app_database.dart (Drift, seed số 113/114/115/EVN)
├─ data/
│  ├─ repositories/   journal_repository.dart (mẫu cho các repo còn lại)
│  └─ services/       backup_import_service.dart (nhập JSON của prototype)
└─ features/    shell, dashboard, journal, sos, common (menu Thêm + nhập sao lưu)
```
Quy tắc: UI → provider → repository → DB. UI không gọi DB trực tiếp.

## Nhập dữ liệu từ bản web cũ
Tab **Thêm → Nhập sao lưu từ bản web cũ**, chọn file `sotay_canhan_backup_*.json`.
Nhập lại nhiều lần không bị trùng (dùng id gốc). Ảnh đính kèm (base64) chưa nhập ở giai đoạn 1.

## Lộ trình tiếp theo
- GĐ2: SQLCipher + mã hóa trường/ảnh, PIN + FaceID/vân tay, sao lưu mã hóa, thông báo nhắc hạn
- GĐ3: GPS, bản đồ + tiện ích gần (Overpass), thời tiết Open-Meteo + cache, SOS theo vị trí, giao thông tự báo cáo
