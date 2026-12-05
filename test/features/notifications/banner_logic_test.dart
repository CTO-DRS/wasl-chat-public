import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/focus_mode_service.dart';
import 'package:wasl_chat/features/chats_list/services/pulse_service.dart';
import 'package:wasl_chat/features/notifications/services/smart_notify_service.dart';

void main() {
  final now = DateTime(2026, 12, 5, 10);
  test('وضع التركيز ينتهي وحده في وقته', () {
    expect(FocusModeService.activeAt(true, null, now), isTrue);
    expect(FocusModeService.activeAt(true, now.add(const Duration(hours: 1)).millisecondsSinceEpoch, now), isTrue);
    expect(FocusModeService.activeAt(true, now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch, now), isFalse);
    expect(FocusModeService.activeAt(false, null, now), isFalse);
  });
  test('«نائم» حتى السابعة صباح الغد', () {
    final p = FocusModeService.presets(DateTime(2026, 12, 5, 23));
    final sleep = p.firstWhere((e) => e.$1 == 'نائم').$2!;
    expect(sleep, DateTime(2026, 12, 6, 7));
  });
  test('التركيز يُسكت المجموعات ويُبقي السؤال المباشر', () {
    final g = SmartNotifyService.plan(
        title: 'سارة · العائلة', body: 'صباح الخير جميعاً', history: NotifyHistory(), now: now, focus: true);
    expect(g.silent, isTrue);
    final d = SmartNotifyService.plan(title: 'سارة', body: 'وين وصلت؟', history: NotifyHistory(), now: now, focus: true);
    expect(d.silent, isFalse);
  });
  test('البطاقات الصغيرة تعدّ من ينتظرك والجديد', () {
    final g = PulseService.glance(const [
      PulseEntry(id: 'a', name: 'سارة', preview: 'متى تصل؟', unread: 1),
      PulseEntry(id: 'b', name: 'العمل', preview: 'تمام', unread: 2, muted: true),
      PulseEntry(id: 'c', name: 'نورة', preview: 'شكراً', unread: 1),
    ], now: now);
    expect(g.waiting, 1);
    expect(g.waitingId, 'a');
    expect(g.fresh, 2);
  });
}
