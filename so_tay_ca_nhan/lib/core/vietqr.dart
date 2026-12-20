import 'dart:convert';

/// Sinh chuỗi VietQR tĩnh (EMVCo, dịch vụ chuyển nhanh NAPAS 247 tới tài khoản).
/// Hãy quét thử bằng app ngân hàng để kiểm tra trước khi dùng thật.
String buildVietQr({required String bin, required String account}) {
  String tlv(String tag, String value) =>
      '$tag${value.length.toString().padLeft(2, '0')}$value';

  final guid = tlv('00', 'A000000727');
  final consumer = tlv('01', tlv('00', bin) + tlv('01', account));
  final service = tlv('02', 'QRIBFTTA');
  final merchant = tlv('38', guid + consumer + service);
  final body = tlv('00', '01') +
      tlv('01', '11') +
      merchant +
      tlv('53', '704') +
      tlv('58', 'VN') +
      '6304';
  return body + _crc16(body);
}

String _crc16(String s) {
  var crc = 0xFFFF;
  for (final b in utf8.encode(s)) {
    crc ^= b << 8;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 0x8000) != 0 ? (crc << 1) ^ 0x1021 : crc << 1;
      crc &= 0xFFFF;
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}

/// Một số ngân hàng phổ biến (BIN theo danh mục NAPAS). Có thể sửa tay trong form.
const kBanks = <String, String>{
  'Vietcombank': '970436',
  'VietinBank': '970415',
  'BIDV': '970418',
  'Agribank': '970405',
  'Techcombank': '970407',
  'MB Bank': '970422',
  'ACB': '970416',
  'VPBank': '970432',
  'Sacombank': '970403',
  'TPBank': '970423',
  'VIB': '970441',
  'SHB': '970443',
  'HDBank': '970437',
  'OCB': '970448',
  'MSB': '970426',
  'SeABank': '970440',
  'Eximbank': '970431',
};

const kWallets = ['MoMo', 'ZaloPay', 'VNPay', 'ShopeePay'];
