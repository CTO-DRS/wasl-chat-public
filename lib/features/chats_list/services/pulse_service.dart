/// «النبض» — السطر الحي أعلى قائمة المحادثات (2026-12). محلي بالكامل.
///
/// يقرأ ما تعرفه القائمة أصلاً (المعاينات المفكوكة على الجهاز، غير المقروء،
/// حالة الشبكة، طابور الإرسال) ويختار جملة واحدة هي الأهم الآن، مع
/// المحادثة التي تفتحها الضغطة. الأولوية: الشبكة ← الاحتيال ← أقرب موعد
/// ← من ينتظر ردك ← الجديد ← كل شيء مقروء.
library;

import 'package:wasl_chat/features/chats/services/smart_line_service.dart';

enum PulseTone { calm, info, attention, danger, offline }

class PulseEntry {
  const PulseEntry({
    required this.id,
    required this.name,
    required this.preview,
    required this.unread,
    this.muted = false,
    this.archived = false,
  });
  final String id;
  final String name;
  final String? preview;
  final int unread;
  final bool muted;
  final bool archived;
}

class Pulse {
  const Pulse(this.greeting, this.line, this.tone, {this.targetId});
  final String greeting;
  final String line;
  final PulseTone tone;

  /// المحادثة التي يفتحها النقر على السطر (إن وُجدت)
  final String? targetId;
}

/// البطاقات الصغيرة تحت البانر — كل واحدة تظهر فقط حين يكون فيها شيء
class Glance {
  const Glance({
    this.waiting = 0,
    this.waitingId,
    this.appointment,
    this.appointmentId,
    this.fresh = 0,
    this.freshId,
  });
  final int waiting;
  final String? waitingId;
  final String? appointment;
  final String? appointmentId;
  final int fresh;
  final String? freshId;

  bool get isEmpty => waiting == 0 && appointment == null && fresh == 0;
}

class PulseService {
  PulseService._();

  static String greeting(DateTime now, {String? name}) {
    final h = now.hour;
    final g = h >= 4 && h < 12
        ? 'صباح الخير'
        : h < 17
            ? 'نهارك سعيد'
            : h < 23
                ? 'مساء الخير'
                : 'ليلة هادئة';
    final n = name?.trim();
    return (n == null || n.isEmpty) ? g : '$g، ${n.split(' ').first}';
  }

  static Pulse compute(
    List<PulseEntry> chats, {
    required DateTime now,
    String? myName,
    bool online = true,
    int queued = 0,
  }) {
    final hi = greeting(now, name: myName);
    if (!online) {
      return Pulse(
          hi,
          queued > 0
              ? 'بلا اتصال · ${_n(queued, 'رسالة تنتظر', 'رسالتان تنتظران', 'رسائل تنتظر', 'رسالة تنتظر')} الشبكة'
              : 'بلا اتصال · ستُرسل رسائلك فور عودة الشبكة',
          PulseTone.offline);
    }
    if (queued > 0) {
      return Pulse(hi, 'أُرسل ${_n(queued, 'رسالة معلّقة', 'رسالتين معلّقتين', 'رسائل معلّقة', 'رسالة معلّقة')}…',
          PulseTone.info);
    }

    final live = chats.where((c) => !c.archived).toList();
    PulseEntry? guard;
    PulseEntry? appt;
    String? apptLabel;
    final waiting = <PulseEntry>[];
    for (final c in live) {
      final s = SmartLineService.forPreview(c.preview, unread: c.unread, now: now);
      if (s == null) continue;
      switch (s.kind) {
        case SmartLineKind.guard:
          guard ??= c;
        case SmartLineKind.appointment:
          if (appt == null) {
            appt = c;
            apptLabel = s.label;
          }
        case SmartLineKind.question:
          if (!c.muted) waiting.add(c);
      }
    }
    if (guard != null) {
      return Pulse(hi, 'رسالة مشبوهة من ${guard.name} · راجعها قبل أي رد', PulseTone.danger,
          targetId: guard.id);
    }
    if (appt != null) {
      return Pulse(hi, '$apptLabel مع ${appt.name}', PulseTone.attention, targetId: appt.id);
    }
    if (waiting.length == 1) {
      return Pulse(hi, '${waiting.first.name} ينتظر ردك', PulseTone.attention,
          targetId: waiting.first.id);
    }
    if (waiting.length > 1) {
      return Pulse(hi, '${waiting.first.name} و${_others(waiting.length - 1)} ينتظرون ردك',
          PulseTone.attention,
          targetId: waiting.first.id);
    }
    final fresh = live.where((c) => c.unread > 0 && !c.muted).toList();
    if (fresh.length == 1) {
      final c = fresh.first;
      return Pulse(hi, 'جديد من ${c.name}', PulseTone.info, targetId: c.id);
    }
    if (fresh.length > 1) {
      return Pulse(hi, _n(fresh.length, 'محادثة جديدة', 'محادثتان جديدتان', 'محادثات جديدة', 'محادثة جديدة'),
          PulseTone.info,
          targetId: fresh.first.id);
    }
    return Pulse(hi, 'كل شيء مقروء · لا شيء ينتظرك', PulseTone.calm);
  }

  /// أرقام البطاقات الصغيرة من نفس قراءة القائمة (بلا شبكة)
  static Glance glance(List<PulseEntry> chats, {required DateTime now}) {
    var waiting = 0;
    String? waitingId;
    String? appt;
    String? apptId;
    var fresh = 0;
    String? freshId;
    for (final c in chats.where((c) => !c.archived)) {
      final s = SmartLineService.forPreview(c.preview, unread: c.unread, now: now);
      if (s?.kind == SmartLineKind.question && !c.muted) {
        waiting++;
        waitingId ??= c.id;
      } else if (s?.kind == SmartLineKind.appointment && appt == null) {
        appt = s!.label;
        apptId = c.id;
      }
      if (c.unread > 0 && !c.muted) {
        fresh++;
        freshId ??= c.id;
      }
    }
    return Glance(
        waiting: waiting,
        waitingId: waitingId,
        appointment: appt,
        appointmentId: apptId,
        fresh: fresh,
        freshId: freshId);
  }

  static String _others(int n) => n == 1 ? 'شخص آخر' : n == 2 ? 'اثنان آخران' : '$n آخرون';

  /// صيغ العدد العربية: 1، 2، 3–10، 11+
  static String _n(int n, String one, String two, String few, String many) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n <= 10) return '$n $few';
    return '$n $many';
  }
}
