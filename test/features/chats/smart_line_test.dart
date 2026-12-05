import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/smart_line_service.dart';

void main() {
  final now = DateTime(2026, 12, 5, 10, 0); // السبت
  test('موعد مفهوم', () {
    final l = SmartLineService.forPreview('تمام، نتقابل الساعة خمسة', unread: 1, now: now)!;
    expect(l.kind, SmartLineKind.appointment);
    expect(l.label, 'موعد اليوم 5 م');
  });
  test('سؤال غير مقروء', () {
    expect(SmartLineService.forPreview('وصلتك الصور؟', unread: 2, now: now)!.kind,
        SmartLineKind.question);
    expect(SmartLineService.forPreview('وصلتك الصور؟', unread: 0, now: now), isNull);
  });
  test('احتيال', () {
    expect(SmartLineService.forPreview('أرسل لي رمز التحقق اللي جاك', unread: 1, now: now)!.kind,
        SmartLineKind.guard);
  });
  test('عادي ووسائط', () {
    expect(SmartLineService.forPreview('شكراً جزيلاً', unread: 1, now: now), isNull);
    expect(SmartLineService.forPreview('📷 صورة', unread: 1, now: now), isNull);
  });
}
