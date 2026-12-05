import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/adaptive_actions.dart';

void main() {
  test('رقم بأرقام عربية يُفهم', () {
    expect(AdaptiveActions.phoneIn('رقمي ٠٥٥١٢٣٤٥٦٧'), '0551234567');
    expect(AdaptiveActions.phoneIn('call +966 55 123 4567'), '+966551234567');
  });
  test('لا رقم هاتف في تاريخ أو مبلغ أو وقت', () {
    expect(AdaptiveActions.phoneIn('حولت 2000 ريال'), isNull);
    expect(AdaptiveActions.phoneIn('الموعد 2026/12/05 الساعة 10:30'), isNull);
  });
  test('رسالة خطرة لا تعرض اتصالاً', () {
    expect(AdaptiveActions.smartChips('اتصل 0551234567', guarded: true), isEmpty);
    expect(AdaptiveActions.smartChips('اتصل 0551234567').single.kind, 'call');
  });
  test('التذكير أولاً وحدّ اثنين', () {
    final c = AdaptiveActions.smartChips('نتقابل في شارع التحلية 12 ورقمي 0551234567',
        reminderLabel: 'ذكّرني');
    expect(c.length, 2);
    expect(c.first.kind, 'promise');
  });
}
