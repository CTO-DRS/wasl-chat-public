import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/smart_order_service.dart';

void main() {
  final now = DateTime(2026, 12, 5, 10);
  Map<String, dynamic> c(String id, {int unread = 1}) => {
        'conversation_id': id,
        'unread': unread,
        'last_at': now.subtract(const Duration(minutes: 30)).toIso8601String(),
      };
  test('سؤال ينتظر ردك يتقدّم على رسالة عادية بنفس الحداثة', () {
    final o = SmartOrderService.order([c('a'), c('b')],
        previews: {'a': 'تمام شكراً لك', 'b': 'وصلك العرض اللي أرسلته؟'}, now: now);
    expect(o.first['conversation_id'], 'b');
  });
  test('رسالة احتيال لا تصعد بغير المقروء', () {
    final o = SmartOrderService.order([c('a', unread: 1), c('b', unread: 5)],
        previews: {'a': 'تمام شكراً لك', 'b': 'أرسل لي رمز التحقق اللي وصلك ضروري'}, now: now);
    expect(o.first['conversation_id'], 'a');
  });
}
