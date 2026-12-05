/// ورقة «ابدأ» الذكية (2026-12) — كلها على الجهاز، بلا أي شبكة.
///
/// - من تراسلهم فعلاً: أكثر المحادثات الفردية فتحاً وحداثةً (حتى 5) لفتحها بلمسة.
/// - اقتراح مجموعة: إن كنت تراسل شخصين أو أكثر في آخر 3 أيام → «مجموعة مع أ و ب»
///   بأعضاء مختارين مسبقاً.
/// - اللصق الذكي: الحافظة لا تُقرأ إلا عند لمستك؛ رابط دعوة → انضمام،
///   @معرّف أو رابط ملف → بحث جاهز.
/// - ترتيب الأوامر بحسب استخدامك (عدّاد محلي).
library;

import 'package:wasl_chat/features/profile/services/username_service.dart';

class StartPerson {
  const StartPerson({
    required this.conversationId,
    required this.otherId,
    required this.name,
    this.avatarUrl,
    this.unread = 0,
  });
  final String conversationId;
  final String otherId;
  final String name;
  final String? avatarUrl;
  final int unread;
}

enum PasteKind { invite, username }

class PasteIntent {
  const PasteIntent(this.kind, this.value, this.label);
  final PasteKind kind;
  final String value;
  final String label;
}

enum StartAct { chat, group }

class StartSheetPlanner {
  StartSheetPlanner._();

  static const maxPeople = 5;
  static const groupWindowDays = 3;

  static bool _isPerson(Map<String, dynamic> c) =>
      c['is_group'] != true &&
      c['is_bot'] != true &&
      c['official'] != true &&
      c['archived'] != true &&
      (c['other_id'] as String?)?.isNotEmpty == true;

  static DateTime? _at(Map<String, dynamic> c) =>
      DateTime.tryParse((c['last_at'] as String?) ?? '');

  /// الدرجة: كل فتحة = 3، ونشاط حديث يضيف حتى 14 (يتلاشى خلال أسبوعين)
  static double score(Map<String, dynamic> c, Map<String, int> opens, DateTime now) {
    final o = (opens[c['conversation_id']] ?? 0).clamp(0, 50);
    final at = _at(c);
    var recency = 0.0;
    if (at != null) {
      final days = now.difference(at).inHours / 24.0;
      if (days < 14) recency = 14 - days;
    }
    return o * 3 + recency;
  }

  static List<StartPerson> people(List<Map<String, dynamic>> chats,
      Map<String, int> opens, DateTime now, String Function(Map<String, dynamic>) nameOf) {
    final cands = chats.where(_isPerson).toList();
    final scored = [
      for (final c in cands) (c, score(c, opens, now)),
    ]..removeWhere((e) => e.$2 <= 0);
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return [
      for (final e in scored.take(maxPeople))
        StartPerson(
          conversationId: e.$1['conversation_id'] as String,
          otherId: e.$1['other_id'] as String,
          name: nameOf(e.$1),
          avatarUrl: e.$1['avatar_url'] as String?,
        ),
    ];
  }

  /// بانتظار ردّك: محادثات فردية فيها رسائل لم تقرأها (الأحدث أولاً، حتى 2)
  static List<StartPerson> awaiting(List<Map<String, dynamic>> chats,
      String Function(Map<String, dynamic>) nameOf) {
    final c = chats
        .where((c) => _isPerson(c) && c['muted'] != true && ((c['unread'] as num?) ?? 0) > 0)
        .toList()
      ..sort((a, b) => ((b['last_at'] as String?) ?? '').compareTo((a['last_at'] as String?) ?? ''));
    return [
      for (final x in c.take(2))
        StartPerson(
          conversationId: x['conversation_id'] as String,
          otherId: x['other_id'] as String,
          name: nameOf(x),
          avatarUrl: x['avatar_url'] as String?,
          unread: (x['unread'] as num).toInt(),
        ),
    ];
  }

  static String awaitingLabel(StartPerson p) =>
      p.unread == 1 ? 'رسالة بانتظار ردّك' : p.unread == 2 ? 'رسالتان بانتظار ردّك' : p.unread <= 10 ? '${p.unread} رسائل بانتظار ردّك' : '${p.unread} رسالة بانتظار ردّك';

  /// ما يكتبه المستخدم في خانة البطاقة: رابط دعوة → انضمام، وإلا بحث بالمعرّف
  static PasteIntent? parseTyped(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return null;
    final p = parsePaste(t);
    if (p != null) return p;
    final u = UsernameService.parseFromInput(t);
    return PasteIntent(PasteKind.username, u ?? UsernameService.normalize(t), 'بحث');
  }

  /// اقتراح مجموعة من أنشط شخصين/ثلاثة في آخر 3 أيام (null إن أقل من اثنين)
  static List<StartPerson>? groupHint(List<StartPerson> people,
      List<Map<String, dynamic>> chats, DateTime now) {
    final recent = <String>{
      for (final c in chats)
        if (_isPerson(c) &&
            _at(c) != null &&
            now.difference(_at(c)!).inDays < groupWindowDays)
          c['conversation_id'] as String,
    };
    final picks = people.where((p) => recent.contains(p.conversationId)).take(3).toList();
    return picks.length >= 2 ? picks : null;
  }

  /// الاسم القصير: الكلمة الأولى، إلا الكنى المركّبة (أبو فهد، أم خالد، عبد الله)
  static String shortName(String name) {
    final w = name.trim().split(RegExp(r'\s+'));
    if (w.length >= 2 && const {'أبو', 'ابو', 'أم', 'ام', 'عبد', 'بن', 'بنت'}.contains(w[0])) {
      return '${w[0]} ${w[1]}';
    }
    return w.first;
  }

  static String groupLabel(List<StartPerson> ps) {
    final first = ps.map((p) => shortName(p.name)).toList();
    if (first.length == 2) return 'مجموعة مع ${first[0]} و${first[1]}';
    return 'مجموعة مع ${first[0]} و${first[1]} و${first[2]}';
  }

  /// يفهم نص الحافظة: رابط دعوة مجموعة، أو @معرّف/رابط ملف. غير ذلك null.
  static PasteIntent? parsePaste(String? raw) {
    final t = (raw ?? '').trim();
    if (t.isEmpty || t.length > 200 || t.contains('\n')) return null;
    final inv = RegExp(r'[?&]g=([a-z0-9]{10})\b', caseSensitive: false).firstMatch(t);
    if (inv != null) {
      return PasteIntent(PasteKind.invite, t, 'انضم إلى المجموعة من الرابط');
    }
    final looksHandle = t.startsWith('@') || t.contains('waslchat.app/@');
    if (!looksHandle) return null;
    final u = UsernameService.parseFromInput(t);
    if (u == null) return null;
    return PasteIntent(PasteKind.username, u, 'مراسلة @$u');
  }

  static List<StartAct> order(Map<String, int> usage) {
    final acts = List.of(StartAct.values);
    acts.sort((a, b) {
      final d = (usage[b.name] ?? 0).compareTo(usage[a.name] ?? 0);
      return d != 0 ? d : a.index.compareTo(b.index);
    });
    return acts;
  }
}
