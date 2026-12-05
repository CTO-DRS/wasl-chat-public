/// الإشعارات الذكية (2026-12) — كلها على الجهاز، بلا خادم ولا نموذج سحابي.
///
/// لكل إشعار رسالة تخطط هذه الخدمة:
/// - التجميع: آخر الأسطر للمحادثة نفسها في إشعار واحد مع العدد
///   («5 رسائل جديدة») بدل استبدال النص بآخر رسالة فقط.
/// - الأولوية: السؤال الموجّه لك (في الخاص، أو بذكر اسمك في مجموعة) يرنّ؛
///   دردشة المجموعة المتتابعة خلال دقيقتين تصل بهدوء بعد أول تنبيه.
/// - الأزرار: رد مقترح قصير يُرسل بنقرة، و«ذكّرني» حين يُفهم موعد.
/// - الحارس: رسالة احتيال محتملة تُعنون بتحذير ولا تُقترح لها ردود.
library;

import 'dart:convert';

import 'package:wasl_chat/features/ai/services/local_ai_service.dart';
import 'package:wasl_chat/features/chats/services/promise_reminder_service.dart';
import 'package:wasl_chat/features/chats/services/smart_guard_service.dart';

class NotifyPlan {
  const NotifyPlan({
    required this.title,
    required this.lines,
    required this.count,
    required this.silent,
    this.smartReply,
    this.remindAt,
    this.remindLabel,
    this.guarded = false,
  });
  final String title;
  final List<String> lines;
  final int count;
  final bool silent;
  final String? smartReply;
  final DateTime? remindAt;
  final String? remindLabel;
  final bool guarded;

  String get body => lines.isEmpty ? '' : lines.last;
}

/// سجل قصير لكل محادثة: الأسطر الأخيرة، والعدد، ووقت آخر تنبيه مسموع
class NotifyHistory {
  NotifyHistory({List<String>? lines, this.count = 0, this.lastAlertMs = 0})
      : lines = lines ?? <String>[];
  final List<String> lines;
  int count;
  int lastAlertMs;

  static const maxLines = 6;

  String encode() => jsonEncode({'l': lines, 'c': count, 'a': lastAlertMs});
  static NotifyHistory decode(String? raw) {
    if (raw == null || raw.isEmpty) return NotifyHistory();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return NotifyHistory(
        lines: (j['l'] as List).map((e) => '$e').toList(),
        count: (j['c'] as num).toInt(),
        lastAlertMs: (j['a'] as num).toInt(),
      );
    } catch (_) {
      return NotifyHistory();
    }
  }
}

class SmartNotifyService {
  SmartNotifyService._();

  static const quietWindow = Duration(minutes: 2);

  /// عنوان المجموعة من الخادم «الاسم · المجموعة»
  static bool isGroupTitle(String title) => title.contains(' · ');

  static bool _isPlainText(String body) =>
      !(body.startsWith('🔒') || body.startsWith('📷') || body.startsWith('🎤') ||
          body.startsWith('🎬') || body.startsWith('📎'));

  static NotifyPlan plan({
    required String title,
    required String body,
    required NotifyHistory history,
    required DateTime now,
    List<String> myNames = const [],
    bool focus = false,
  }) {
    final group = isGroupTitle(title);
    final sender = group ? title.split(' · ').first : title;
    final chatName = group ? title.split(' · ').last : title;
    final line = group ? '$sender: $body' : body;

    history.lines.add(line);
    while (history.lines.length > NotifyHistory.maxLines) {
      history.lines.removeAt(0);
    }
    history.count += 1;

    final plain = _isPlainText(body);
    final guard = plain && SmartGuardService.enabled.value ? SmartGuardService.analyze(body) : null;
    final guarded = guard?.level == GuardLevel.danger;

    final n = LocalAiService.normalize(body);
    final question = plain && (body.contains('؟') || body.contains('?'));
    final mentioned = myNames.any((m) => m.trim().length >= 2 &&
        n.contains(LocalAiService.normalize(m.trim())));
    final directed = guarded || mentioned || (!group && question);

    // الهدوء: محادثة جماعية متتابعة بلا توجيه لك تُحدَّث بصمت بعد أول تنبيه
    final sinceAlert = now.millisecondsSinceEpoch - history.lastAlertMs;
    // وضع التركيز: كل ما ليس موجّهاً لك يصل بصمت
    final silent = !directed && (focus || (group && sinceAlert < quietWindow.inMilliseconds));
    if (!silent) history.lastAlertMs = now.millisecondsSinceEpoch;

    String? reply;
    if (plain && !guarded && (question || !group)) {
      final r = LocalAiService.smartReplies(body);
      if (r.isNotEmpty) reply = r.first;
    }

    DateTime? remindAt;
    String? remindLabel;
    if (plain && !guarded) {
      final p = PromiseReminderService.detect('n', body, now);
      if (p != null && p.confidence >= 0.6) {
        final at = PromiseReminderService.resolveDate(p, now);
        if (at != null && at.isAfter(now)) {
          // قبل الموعد بنصف ساعة إن عُرفت الساعة، وإلا صباح ذلك اليوم
          remindAt = p.hour != null ? at.subtract(const Duration(minutes: 30)) : at;
          if (!remindAt.isAfter(now)) remindAt = at;
          remindLabel = 'ذكّرني';
        }
      }
    }

    final c = history.count;
    final head = guarded
        ? 'تنبيه: ${guard!.title} — $sender'
        : c <= 1
            ? title
            : group
                ? '$chatName · ${_count(c)}'
                : '$sender · ${_count(c)}';
    return NotifyPlan(
      title: head,
      lines: List.unmodifiable(history.lines),
      count: c,
      silent: silent,
      smartReply: reply,
      remindAt: remindAt,
      remindLabel: remindLabel,
      guarded: guarded,
    );
  }

  static String _count(int c) => c == 2
      ? 'رسالتان جديدتان'
      : c <= 10
          ? '$c رسائل جديدة'
          : '$c رسالة جديدة';

  /// نص ملخص المجموعة عبر المحادثات: «3 محادثات · 12 رسالة»
  static String summaryLine(int chats, int messages) {
    final ch = chats == 1 ? 'محادثة' : chats == 2 ? 'محادثتان' : '$chats محادثات';
    final ms = messages == 1
        ? 'رسالة'
        : messages == 2
            ? 'رسالتان'
            : messages <= 10
                ? '$messages رسائل'
                : '$messages رسالة';
    return '$ch · $ms';
  }

  /// معرّفات أزرار الإشعار تحمل قيمتها (لا حالة في العزل الخلفي)
  static const replyPrefix = 'wa_sr:';
  static const remindPrefix = 'wa_rm:';
  static String replyActionId(String text) => '$replyPrefix$text';
  static String remindActionId(DateTime at) => '$remindPrefix${at.millisecondsSinceEpoch}';
  static String? replyFrom(String? actionId) =>
      actionId != null && actionId.startsWith(replyPrefix) ? actionId.substring(replyPrefix.length) : null;
  static DateTime? remindFrom(String? actionId) {
    if (actionId == null || !actionId.startsWith(remindPrefix)) return null;
    final ms = int.tryParse(actionId.substring(remindPrefix.length));
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }
}
