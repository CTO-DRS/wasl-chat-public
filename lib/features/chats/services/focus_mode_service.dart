import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// «وضع التركيز» وحالتك السريعة (2026-12): «مشغول» أو «في اجتماع» أو «نائم»
/// تُسكت ما ليس موجّهاً لك — رسائل المجموعات العامة والأخبار — وتُبقي الأسئلة
/// المباشرة وذكر اسمك وتحذيرات الاحتيال، وتنتهي وحدها في وقتها.
/// محلي بالكامل؛ مسار الإشعارات يقرأ نفس المفتاح.
class FocusModeService {
  FocusModeService._();

  static const key = 'wasl.focus_mode.v1';
  static const _kUntil = 'wasl.focus_mode.until.v1';
  static const _kLabel = 'wasl.focus_mode.label.v1';

  static final ValueNotifier<bool> on = ValueNotifier(false);
  static final ValueNotifier<String?> label = ValueNotifier(null);
  static DateTime? until;

  /// الحالات الجاهزة: الاسم ومدتها (null = حتى تطفئه)
  static List<(String, DateTime?)> presets(DateTime now) {
    var morning = DateTime(now.year, now.month, now.day, 7);
    if (!morning.isAfter(now)) morning = morning.add(const Duration(days: 1));
    return [
      ('مشغول', now.add(const Duration(hours: 2))),
      ('في اجتماع', now.add(const Duration(hours: 1))),
      ('نائم', morning),
      ('تركيز', null),
    ];
  }

  /// يعيد true إن كان الإسكات فعّالاً الآن (ويطفئه إن انتهت مدته)
  static bool activeAt(bool stored, int? untilMs, DateTime now) =>
      stored && (untilMs == null || untilMs > now.millisecondsSinceEpoch);

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final u = p.getInt(_kUntil);
      final act = activeAt(p.getBool(key) ?? false, u, DateTime.now());
      if (!act && (p.getBool(key) ?? false)) await p.setBool(key, false);
      on.value = act;
      until = act && u != null ? DateTime.fromMillisecondsSinceEpoch(u) : null;
      label.value = act ? p.getString(_kLabel) : null;
    } catch (_) {}
  }

  static Future<void> set(String? name, {DateTime? to}) async {
    on.value = name != null;
    label.value = name;
    until = name == null ? null : to;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(key, on.value);
      if (to == null || name == null) {
        await p.remove(_kUntil);
      } else {
        await p.setInt(_kUntil, to.millisecondsSinceEpoch);
      }
      if (name == null) {
        await p.remove(_kLabel);
      } else {
        await p.setString(_kLabel, name);
      }
    } catch (_) {}
  }

  static Future<void> toggle() => on.value ? set(null) : set('تركيز');
}
