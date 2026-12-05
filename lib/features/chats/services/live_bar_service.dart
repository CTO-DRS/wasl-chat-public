/// الشريط العلوي الحي في المحادثة (2026-12) — على الجهاز.
///
/// سطر واحد تحت اسم المحادثة يقول أهم ما يحدث الآن، بالترتيب:
/// 1. «يكتب رداً طويلاً…» حين تستمر الكتابة 12 ثانية فأكثر.
/// 2. موعد قريب فُهم من رسائل المحادثة: «موعدكما بعد ساعة · 5:00 م».
/// وإلا يعود السطر العادي (متصل، قرأ رسالتك…).
library;

import 'package:wasl_chat/features/chats/services/promise_reminder_service.dart';

class LiveAppointment {
  const LiveAppointment(this.at, this.messageId);
  final DateTime at;
  final String messageId;
}

class LiveBarService {
  LiveBarService._();

  static const longTyping = Duration(seconds: 12);
  static const horizon = Duration(hours: 6);

  static bool isLongTyping(DateTime? since, DateTime now) =>
      since != null && now.difference(since) >= longTyping;

  /// أقرب موعد قادم خلال 6 ساعات من آخر الرسائل. كل رسالة تُفهم بالنسبة
  /// لوقت إرسالها: «بكرة الساعة 5» المرسلة أمس تعني اليوم.
  static LiveAppointment? nextAppointment(
    Iterable<({String id, String text, DateTime sentAt})> msgs,
    DateTime now,
  ) {
    LiveAppointment? best;
    for (final m in msgs) {
      final p = PromiseReminderService.detect(m.id, m.text, m.sentAt);
      if (p == null || p.confidence < 0.6 || p.hour == null) continue;
      final at = PromiseReminderService.resolveDate(p, m.sentAt);
      if (at == null || !at.isAfter(now) || at.difference(now) > horizon) continue;
      if (best == null || at.isBefore(best.at)) best = LiveAppointment(at, m.id);
    }
    return best;
  }

  static String clock(DateTime t) {
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final mm = t.minute.toString().padLeft(2, '0');
    return '$h12:$mm ${t.hour < 12 ? 'ص' : 'م'}';
  }

  static String until(Duration d) {
    final m = d.inMinutes;
    if (m < 1) return 'الآن';
    if (m < 60) {
      if (m == 1) return 'بعد دقيقة';
      if (m == 2) return 'بعد دقيقتين';
      return m <= 10 ? 'بعد $m دقائق' : 'بعد $m دقيقة';
    }
    final h = (m / 60).round();
    if (h == 1) return 'بعد ساعة';
    if (h == 2) return 'بعد ساعتين';
    return 'بعد $h ساعات';
  }

  static String appointmentLine(LiveAppointment a, DateTime now, {required bool group}) =>
      '${group ? 'الموعد' : 'موعدكما'} ${until(a.at.difference(now))} · ${clock(a.at)}';
}
