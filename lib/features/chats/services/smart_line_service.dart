/// السطر الذكي في قائمة المحادثات (2026-12) — محلي بالكامل.
///
/// يقرأ معاينة آخر رسالة (مفكوكة على الجهاز) مع عدد غير المقروء، ويعيد
/// وسماً قصيراً واحداً يسبق المعاينة: تنبيه احتيال، أو موعد مفهوم، أو
/// «ينتظر ردك» لسؤال لم تقرأه بعد. لا شيء يغادر الهاتف.
library;

import 'package:wasl_chat/features/chats/services/promise_reminder_service.dart';
import 'package:wasl_chat/features/chats/services/smart_guard_service.dart';

enum SmartLineKind { guard, appointment, question }

class SmartLine {
  const SmartLine(this.kind, this.label);
  final SmartLineKind kind;
  final String label;
}

class SmartLineService {
  SmartLineService._();

  static SmartLine? forPreview(String? text, {required int unread, DateTime? now}) {
    if (text == null || text.trim().length < 3) return null;
    if (text.startsWith('🔒') || text.startsWith('📷') || text.startsWith('🎤') ||
        text.startsWith('🎬') || text.startsWith('📎')) {
      return null;
    }
    if (unread > 0 && SmartGuardService.enabled.value) {
      final g = SmartGuardService.analyze(text);
      if (g != null && g.level == GuardLevel.danger) {
        return const SmartLine(SmartLineKind.guard, 'احذر');
      }
    }
    final t = now ?? DateTime.now();
    final p = PromiseReminderService.detect('line', text, t);
    if (p != null && p.confidence >= 0.6) {
      final at = PromiseReminderService.resolveDate(p, t);
      if (at != null && at.isAfter(t)) {
        return SmartLine(SmartLineKind.appointment, _when(at, t, p.hour != null));
      }
    }
    if (unread > 0 && (text.contains('؟') || text.contains('?'))) {
      return const SmartLine(SmartLineKind.question, 'ينتظر ردك');
    }
    return null;
  }

  static String _when(DateTime at, DateTime now, bool hasTime) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = day.difference(today).inDays;
    const names = {
      DateTime.saturday: 'السبت', DateTime.sunday: 'الأحد', DateTime.monday: 'الإثنين',
      DateTime.tuesday: 'الثلاثاء', DateTime.wednesday: 'الأربعاء',
      DateTime.thursday: 'الخميس', DateTime.friday: 'الجمعة',
    };
    final d = diff == 0 ? 'اليوم' : diff == 1 ? 'غداً' : names[at.weekday]!;
    if (!hasTime) return 'موعد $d';
    final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final m = at.minute == 0 ? '' : ':${at.minute.toString().padLeft(2, '0')}';
    return 'موعد $d $h$m ${at.hour < 12 ? 'ص' : 'م'}';
  }
}
