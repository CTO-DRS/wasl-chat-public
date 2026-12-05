import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/live_bar_service.dart';

void main() {
  final now = DateTime(2026, 12, 5, 16, 0);
  test('كتابة طويلة', () {
    expect(LiveBarService.isLongTyping(now.subtract(const Duration(seconds: 13)), now), isTrue);
    expect(LiveBarService.isLongTyping(now.subtract(const Duration(seconds: 3)), now), isFalse);
    expect(LiveBarService.isLongTyping(null, now), isFalse);
  });
  test('موعد قريب بالنسبة لوقت الإرسال', () {
    final a = LiveBarService.nextAppointment([
      (id: '1', text: 'نتقابل بكرة الساعة خمسة', sentAt: DateTime(2026, 12, 4, 20)),
      (id: '2', text: 'كيفك', sentAt: DateTime(2026, 12, 5, 9)),
    ], now);
    expect(a!.messageId, '1');
    expect(a.at, DateTime(2026, 12, 5, 17));
    expect(LiveBarService.appointmentLine(a, now, group: false), 'موعدكما بعد ساعة · 5:00 م');
  });
  test('الماضي والبعيد لا يظهران', () {
    expect(LiveBarService.nextAppointment([
      (id: '1', text: 'نتقابل الساعة ثلاثة', sentAt: DateTime(2026, 12, 5, 9)),
    ], now), isNull);
  });
  test('صيغ المدة', () {
    expect(LiveBarService.until(const Duration(minutes: 40)), 'بعد 40 دقيقة');
    expect(LiveBarService.until(const Duration(minutes: 5)), 'بعد 5 دقائق');
    expect(LiveBarService.until(const Duration(minutes: 125)), 'بعد ساعتين');
  });
}
