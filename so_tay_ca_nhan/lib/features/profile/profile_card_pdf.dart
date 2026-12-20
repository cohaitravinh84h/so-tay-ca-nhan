import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';

/// Xuất / in thẻ hồ sơ cá nhân (A6 ngang). Lưu ý: font Noto Sans được tải qua mạng
/// ở lần in đầu (để hiển thị đủ dấu tiếng Việt); giai đoạn 2 sẽ đóng gói font vào app.
Future<void> printProfileCard(Profile p) async {
  final regular = await PdfGoogleFonts.notoSansRegular();
  final bold = await PdfGoogleFonts.notoSansBold();
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: regular, bold: bold));

  pw.Widget row(String k, String v) => v.isEmpty
      ? pw.SizedBox()
      : pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.SizedBox(width: 90, child: pw.Text(k, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 9))),
            pw.Expanded(child: pw.Text(v, style: const pw.TextStyle(fontSize: 10))),
          ]),
        );

  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a6.landscape,
    margin: const pw.EdgeInsets.all(18),
    build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('THẺ HỒ SƠ CÁ NHÂN',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: PdfColors.indigo700)),
      pw.Divider(color: PdfColors.indigo300),
      pw.Text(p.fullName.isEmpty ? '(Chưa nhập họ tên)' : p.fullName,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 15)),
      pw.SizedBox(height: 6),
      row('Chức danh', p.title),
      row('Đơn vị', p.organization),
      row('Ngày sinh', p.dob == null ? '' : formatDate(p.dob)),
      row('Điện thoại', p.phone),
      row('Email', p.email),
      row('Địa chỉ', p.address),
      row('Nhóm máu', p.bloodType),
      row('Liên hệ khẩn cấp',
          [p.emergencyContactName, p.emergencyContactPhone].where((e) => e.isNotEmpty).join(' - ')),
    ]),
  ));

  await Printing.layoutPdf(name: 'the_ho_so_ca_nhan', onLayout: (_) => doc.save());
}
