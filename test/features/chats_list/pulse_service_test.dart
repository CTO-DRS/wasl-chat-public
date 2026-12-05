import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats_list/services/pulse_service.dart';

void main() {
  final now = DateTime(2026, 12, 5, 9);
  PulseEntry e(String id, String name, String? p, int u, {bool muted = false}) =>
      PulseEntry(id: id, name: name, preview: p, unread: u, muted: muted);

  test('greeting by hour with first name', () {
    expect(PulseService.greeting(now, name: 'رشيد نجيب'), 'صباح الخير، رشيد');
    expect(PulseService.greeting(DateTime(2026, 12, 5, 20)), 'مساء الخير');
  });

  test('offline wins and counts the queue', () {
    final p = PulseService.compute([e('1', 'سارة', 'هلا؟', 2)], now: now, online: false, queued: 3);
    expect(p.tone, PulseTone.offline);
    expect(p.line, contains('3 رسائل'));
  });

  test('question waiting names the person and targets the chat', () {
    final p = PulseService.compute([e('1', 'أحمد', 'وصلك العرض؟', 1)], now: now);
    expect(p.line, 'أحمد ينتظر ردك');
    expect(p.targetId, '1');
  });

  test('muted questions do not nag', () {
    final p = PulseService.compute([e('1', 'أحمد', 'وصلك العرض؟', 1, muted: true)], now: now);
    expect(p.tone, isNot(PulseTone.attention));
  });

  test('all read is calm with no target', () {
    final p = PulseService.compute([e('1', 'سارة', 'تمام', 0)], now: now);
    expect(p.tone, PulseTone.calm);
    expect(p.targetId, isNull);
  });
}
