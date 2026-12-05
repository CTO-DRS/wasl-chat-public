import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/home_shell/services/start_sheet_planner.dart';

void main() {
  final now = DateTime.utc(2026, 12, 5, 6);
  Map<String, dynamic> dm(String id, int hoursAgo, {bool group = false, bool bot = false}) => {
        'conversation_id': id,
        'other_id': 'u$id',
        'title': 'شخص $id',
        'is_group': group,
        'is_bot': bot,
        'last_at': now.subtract(Duration(hours: hoursAgo)).toIso8601String(),
      };
  String nameOf(Map<String, dynamic> c) => c['title'] as String;

  test('people: DMs only, ranked by opens and recency, max 5', () {
    final chats = [
      dm('a', 1), dm('b', 200), dm('c', 30), dm('g', 1, group: true), dm('x', 1, bot: true),
      dm('d', 5), dm('e', 6), dm('f', 7), dm('old', 24 * 40),
    ];
    final ps = StartSheetPlanner.people(chats, {'b': 10}, now, nameOf);
    expect(ps.length, 5);
    expect(ps.first.conversationId, 'b'); // فُتحت كثيراً
    expect(ps.any((p) => p.conversationId == 'g' || p.conversationId == 'x'), isFalse);
    expect(ps.any((p) => p.conversationId == 'old'), isFalse);
  });

  test('group hint needs two recent people', () {
    final chats = [dm('a', 2), dm('b', 24 * 5)];
    final ps = StartSheetPlanner.people(chats, const {}, now, nameOf);
    expect(StartSheetPlanner.groupHint(ps, chats, now), isNull);
    final chats2 = [dm('a', 2), dm('b', 10)];
    final ps2 = StartSheetPlanner.people(chats2, const {}, now, nameOf);
    final h = StartSheetPlanner.groupHint(ps2, chats2, now)!;
    expect(StartSheetPlanner.groupLabel(h), 'مجموعة مع شخص وشخص');
  });

  test('paste: invite link, handle, profile link, plain text ignored', () {
    expect(StartSheetPlanner.parsePaste('https://waslchat.app/join?g=abcde12345')!.kind,
        PasteKind.invite);
    expect(StartSheetPlanner.parsePaste('@rashid_dev')!.value, 'rashid_dev');
    expect(StartSheetPlanner.parsePaste('https://waslchat.app/@rashid_dev')!.label,
        'مراسلة @rashid_dev');
    expect(StartSheetPlanner.parsePaste('مرحبا كيف حالك'), isNull);
    expect(StartSheetPlanner.parsePaste('hello'), isNull);
  });

  test('short names keep kunya', () {
    expect(StartSheetPlanner.shortName('أبو فهد العتيبي'), 'أبو فهد');
    expect(StartSheetPlanner.shortName('سارة القحطاني'), 'سارة');
  });

  test('awaiting: unread DMs, not muted, newest first, max 2', () {
    final chats = [
      {...dm('a', 5), 'unread': 1},
      {...dm('b', 1), 'unread': 12},
      {...dm('c', 2), 'unread': 3, 'muted': true},
      {...dm('d', 3), 'unread': 2},
      {...dm('g', 1, group: true), 'unread': 9},
    ];
    final w = StartSheetPlanner.awaiting(chats, nameOf);
    expect(w.map((p) => p.conversationId), ['b', 'd']);
    expect(StartSheetPlanner.awaitingLabel(w.first), '12 رسالة بانتظار ردّك');
    expect(StartSheetPlanner.awaitingLabel(w.last), 'رسالتان بانتظار ردّك');
  });

  test('typed: invite link joins, anything else searches', () {
    expect(StartSheetPlanner.parseTyped('https://waslchat.app/join?g=abcde12345')!.kind,
        PasteKind.invite);
    expect(StartSheetPlanner.parseTyped('@Sara_1')!.value, 'sara_1');
    expect(StartSheetPlanner.parseTyped('  '), isNull);
  });

  test('order by usage', () {
    expect(StartSheetPlanner.order(const {}), [StartAct.chat, StartAct.group]);
    expect(StartSheetPlanner.order(const {'group': 3, 'chat': 1}).first, StartAct.group);
  });
}
