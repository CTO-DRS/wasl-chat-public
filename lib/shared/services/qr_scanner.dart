/// اختيار ماسح QR حسب المنصة:
/// - الجوال (له dart:io): كاميرا حقيقية عبر mobile_scanner.
/// - الويب: بديل رسالة يعتمد المقارنة اليدوية (لا سلاسل كاميرا على الويب هنا).
export 'package:wasl_chat/shared/services/qr_scanner_stub.dart' if (dart.library.io) 'package:wasl_chat/shared/services/qr_scanner_mobile.dart';
