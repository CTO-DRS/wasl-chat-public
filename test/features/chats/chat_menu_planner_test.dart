import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/chat_menu_planner.dart';

void main() {
  final now = DateTime(2026, 12, 5);
  test('مجموعة صاخبة تقترح الكتم', () {
    final s = ChatMenuPlanner.suggest(
        unread: 42, isGroup: true, muted: false, pinned: false, archived: false, now: now);
    expect(s!.act, ChatMenuAct.mute);
  });
  test('غير مقروءة تقترح التمييز', () {
    final s = ChatMenuPlanner.suggest(
        unread: 2, isGroup: false, muted: false, pinned: false, archived: false, now: now);
    expect(s!.act, ChatMenuAct.markRead);
    expect(s.reason, 'رسالتان لم تقرأهما');
  });
  test('قديمة تقترح الأرشفة، والمثبتة لا', () {
    final old = now.subtract(const Duration(days: 45));
    expect(ChatMenuPlanner.suggest(unread: 0, isGroup: false, muted: false, pinned: false,
            archived: false, lastAt: old, now: now)!.act, ChatMenuAct.archive);
    expect(ChatMenuPlanner.suggest(unread: 0, isGroup: false, muted: false, pinned: true,
            archived: false, lastAt: old, now: now), isNull);
  });
  test('ترتيب بالاستخدام', () {
    final o = ChatMenuPlanner.order(
        [ChatMenuAct.pin, ChatMenuAct.mute, ChatMenuAct.archive], {'archive': 5, 'mute': 2});
    expect(o, [ChatMenuAct.archive, ChatMenuAct.mute, ChatMenuAct.pin]);
    expect(ChatMenuPlanner.order([ChatMenuAct.pin, ChatMenuAct.mute], {}),
        [ChatMenuAct.pin, ChatMenuAct.mute]);
  });
}
