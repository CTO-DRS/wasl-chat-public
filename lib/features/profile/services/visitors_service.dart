import 'package:flutter/foundation.dart';

import 'package:wasl_chat/app/config.dart';

class ProfileVisitor {
  const ProfileVisitor(this.id, this.name, this.avatarUrl, this.at);
  final String id;
  final String name;
  final String? avatarUrl;
  final DateTime at;
}

/// «زوّار ملفك» (2026-12) — مطفأة افتراضياً ومتبادلة: من يفعّلها تُسجَّل
/// زياراته ويرى زوّاره المفعّلين مثله فقط، وتُمحى بعد 30 يوماً، ولا يظهر
/// المحظورون. الخادم يفرض كل ذلك (ترحيل 052) والجدول مغلق على العملاء.
class VisitorsService {
  VisitorsService._();

  static final ValueNotifier<bool> on = ValueNotifier(false);
  static final ValueNotifier<int> count = ValueNotifier(0);

  static Future<void> load() async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;
      final p = await supabase.from('profiles').select('visitors_on').eq('id', uid).single();
      on.value = p['visitors_on'] == true;
      if (on.value) await list();
    } catch (_) {}
  }

  static Future<void> record(String? target) async {
    if (target == null || !on.value) return;
    try {
      await supabase.rpc('record_profile_view', params: {'target': target});
    } catch (_) {}
  }

  static Future<List<ProfileVisitor>> list() async {
    try {
      final rows = await supabase.rpc('my_profile_visitors') as List<dynamic>;
      final out = [
        for (final r in rows.cast<Map<String, dynamic>>())
          ProfileVisitor(
            r['viewer'] as String,
            ((r['display_name'] as String?)?.trim().isNotEmpty == true
                ? r['display_name']
                : r['username'] ?? 'مستخدم') as String,
            r['avatar_url'] as String?,
            DateTime.tryParse(r['at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
          ),
      ];
      count.value = out.length;
      return out;
    } catch (_) {
      return const [];
    }
  }

  static Future<bool> setOn(bool v) async {
    try {
      await supabase.rpc('set_visitors_on', params: {'on_': v});
      on.value = v;
      if (!v) count.value = 0;
      return true;
    } catch (_) {
      return false;
    }
  }
}
