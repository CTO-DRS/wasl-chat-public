import 'package:shared_preferences/shared_preferences.dart';

import 'package:wasl_chat/app/config.dart';
import 'package:wasl_chat/features/chats/services/forward_service.dart';

/// «طيف» (2026-12) — اسم وصل للحالات/القصص، بفكرة رشيد: لحظة تمرّ أمام من
/// تحب ثم تتلاشى. ما يميّزه عن القصص المعتادة:
/// - يخفت تدريجياً على مدى عمره (24 ساعة) بدل أن يختفي فجأة، وحلقته قوسٌ
///   يقصر بما بقي من عمره.
/// - «صدى»: تفاعل بلمسة يصل لصاحبه رسالةً مشفّرة في محادثتكما الخاصة.
/// - الرد عليه يصل خيطاً في المحادثة نفسها مقتبساً منه.
/// - لمن: «الكل» (شركاء المحادثات الفردية) أو «المقرّبون» الذين تختارهم —
///   ومن ليس في الدائرة لا يُغلَّف له مفتاح ولا يرى أن هناك طيفاً أصلاً
///   (ترحيل 053 يقصر التغذية على من يملك ظرفاً).
class TaifService {
  TaifService._();

  static const name = 'طيف';
  static const echoes = ['❤️', '😂', '😮', '👏', '🤲'];

  static const _modeKey = 'wasl.taif.audience.v1';
  static const _closeKey = 'wasl.taif.close.v1';

  // ---------- الخفوت ----------

  /// ما بقي من عمر الطيف 0..1 (1 = نُشر الآن)
  static double life(DateTime? created, DateTime? expires, DateTime now) {
    if (created == null || expires == null) return 1;
    final total = expires.difference(created).inSeconds;
    if (total <= 0) return 0;
    final left = expires.difference(now).inSeconds;
    return (left / total).clamp(0.0, 1.0);
  }

  /// شفافية المحتوى: كامل في ربعه الأول ثم يخفت حتى 0.45 — يبقى مقروءاً
  static double opacity(double life) {
    if (life >= .75) return 1;
    return .45 + .55 * (life / .75);
  }

  /// تشبّع الألوان: يبهت مع العمر حتى 0.35
  static double saturation(double life) => .35 + .65 * life.clamp(0.0, 1.0);

  /// «يتلاشى بعد 5 س» / «يتلاشى بعد 20 د» / «يتلاشى الآن»
  static String fadesIn(DateTime? expires, DateTime now) {
    if (expires == null) return '';
    final d = expires.difference(now);
    if (d.inMinutes < 1) return 'يتلاشى الآن';
    if (d.inHours < 1) return 'يتلاشى بعد ${d.inMinutes} د';
    return 'يتلاشى بعد ${d.inHours} س';
  }

  /// مصفوفة تشبّع لـ ColorFilter.matrix
  static List<double> saturationMatrix(double s) {
    const r = .2126, g = .7152, b = .0722;
    final i = 1 - s;
    return [
      r * i + s, g * i, b * i, 0, 0,
      r * i, g * i + s, b * i, 0, 0,
      r * i, g * i, b * i + s, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  // ---------- الصدى والرد ----------

  static String _snip(String? text) {
    final t = (text ?? '').replaceAll('\n', ' ').trim();
    if (t.isEmpty) return '';
    return t.length > 40 ? '${t.substring(0, 40)}…' : t;
  }

  static String echoText(String emoji, {String? snippet, String kind = 'text'}) {
    final s = _snip(snippet);
    final what = kind == 'image' ? ' (صورة)' : kind == 'video' ? ' (فيديو)' : '';
    return s.isEmpty ? 'صدى $emoji على طيفك$what' : 'صدى $emoji على طيفك: «$s»';
  }

  static String replyText(String text, {String? snippet, String kind = 'text'}) {
    final s = _snip(snippet);
    final what = kind == 'image' ? 'صورة' : kind == 'video' ? 'فيديو' : '';
    final q = s.isNotEmpty ? '«$s»' : what;
    return '↩ على طيفك${q.isEmpty ? '' : ' $q'}\n${text.trim()}';
  }

  /// محادثتي الخاصة مع صاحب الطيف (صف my_chats) — null إن لم توجد
  static Future<Map<String, dynamic>?> dmWith(String authorId) async {
    final rows = await supabase.rpc('my_chats');
    for (final r in List<Map<String, dynamic>>.from(rows as List)) {
      if (r['is_group'] != true && r['other_id'] == authorId) return r;
    }
    return null;
  }

  /// يرسل الصدى/الرد مشفّراً في المحادثة الخاصة. يعيد false عند الفشل.
  static Future<bool> sendToAuthor(String authorId, String text) async {
    try {
      final chat = await dmWith(authorId);
      if (chat == null) return false;
      return await ForwardService.send(target: chat, type: 'text', text: text);
    } catch (_) {
      return false;
    }
  }

  // ---------- الجمهور ----------

  static Future<bool> closeOnly() async =>
      (await SharedPreferences.getInstance()).getString(_modeKey) == 'close';

  static Future<void> setCloseOnly(bool v) async =>
      (await SharedPreferences.getInstance()).setString(_modeKey, v ? 'close' : 'all');

  static Future<Set<String>> closeIds() async =>
      ((await SharedPreferences.getInstance()).getStringList(_closeKey) ?? const []).toSet();

  static Future<void> setCloseIds(Set<String> ids) async =>
      (await SharedPreferences.getInstance()).setStringList(_closeKey, ids.toList());

  /// يقصر الجمهور على المقرّبين حين يُطلب — والدائرة الفارغة تعني لا أحد
  static List<Map<String, dynamic>> filterAudience(
      List<Map<String, dynamic>> targets, {required bool closeOnly, required Set<String> close}) {
    if (!closeOnly) return targets;
    return [for (final t in targets) if (close.contains(t['id'])) t];
  }
}
