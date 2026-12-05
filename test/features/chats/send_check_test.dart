import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/send_check_service.dart';

void main() {
  SendCheckKind? k(String s) => SendCheckService.check(s)?.kind;
  test('مرفق مذكور', () {
    expect(k('أرفقت لك العرض، شوفه'), SendCheckKind.missingAttachment);
    expect(k('Please see attached'), SendCheckKind.missingAttachment);
  });
  test('رقم بطاقة صالح فقط', () {
    expect(k('بطاقتي 4111 1111 1111 1111'), SendCheckKind.cardNumber);
    expect(k('رقم الطلب 4111111111111112'), isNull);
    expect(k('جوالي 0551234567'), isNull);
  });
  test('آيبان', () {
    expect(k('حول على SA03 8000 0000 6080 1016 7519'), SendCheckKind.iban);
  });
  test('كلام عادي', () {
    expect(k('نتقابل الساعة خمسة'), isNull);
  });
}
