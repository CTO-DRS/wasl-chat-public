import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/notifications/services/smart_notify_service.dart';

void main() {
  final now = DateTime(2026, 12, 5, 10, 0);
  test('تجميع وعدّ في الخاص', () {
    final h = NotifyHistory();
    SmartNotifyService.plan(title: 'سارة', body: 'هلا', history: h, now: now);
    final p = SmartNotifyService.plan(title: 'سارة', body: 'وصلتك الصور؟', history: h, now: now);
    expect(p.count, 2);
    expect(p.title, 'سارة · رسالتان جديدتان');
    expect(p.lines, ['هلا', 'وصلتك الصور؟']);
    expect(p.silent, isFalse);
    expect(p.smartReply, isNotNull);
  });
  test('دردشة المجموعة المتتابعة بهدوء، والذكر يرنّ', () {
    final h = NotifyHistory();
    final a = SmartNotifyService.plan(title: 'أحمد · العائلة', body: 'صباح الخير', history: h, now: now);
    expect(a.silent, isFalse);
    final b = SmartNotifyService.plan(
        title: 'نورة · العائلة', body: 'صباح النور', history: h, now: now.add(const Duration(seconds: 30)));
    expect(b.silent, isTrue);
    expect(b.title, 'العائلة · رسالتان جديدتان');
    final c = SmartNotifyService.plan(
        title: 'أمي · العائلة', body: 'رشيد متى توصل', history: h,
        now: now.add(const Duration(seconds: 50)), myNames: ['رشيد']);
    expect(c.silent, isFalse);
  });
  test('موعد يعطي ذكّرني قبل نصف ساعة', () {
    final p = SmartNotifyService.plan(
        title: 'سارة', body: 'نتقابل الساعة خمسة', history: NotifyHistory(), now: now);
    expect(p.remindAt, DateTime(2026, 12, 5, 16, 30));
  });
  test('احتيال: عنوان تحذير بلا رد مقترح', () {
    final p = SmartNotifyService.plan(
        title: 'رقم غريب', body: 'أرسل لي رمز التحقق اللي وصلك', history: NotifyHistory(), now: now);
    expect(p.guarded, isTrue);
    expect(p.title, startsWith('تنبيه'));
    expect(p.smartReply, isNull);
  });
  test('معرّفات الأزرار', () {
    expect(SmartNotifyService.replyFrom(SmartNotifyService.replyActionId('تمام')), 'تمام');
    final at = DateTime(2026, 12, 5, 16, 30);
    expect(SmartNotifyService.remindFrom(SmartNotifyService.remindActionId(at)), at);
    expect(SmartNotifyService.summaryLine(3, 12), '3 محادثات · 12 رسالة');
  });
}
