/// موافقة الذكاء السحابي لكل محادثة (2026-12).
///
/// الذكاء على الجهاز (الحارس، الملخص المحلي، الاقتراحات) لا يحتاج موافقة.
/// أما ما يرسل نصاً إلى وصل AI السحابي (الترجمة الأدق، الملخص السحابي،
/// تفريغ الصوت) فيخضع لاختيار المحادثة:
/// - ask (الافتراضي): يُسأل عند أول استخدام.
/// - allow: مسموح لهذه المحادثة.
/// - local: على الجهاز فقط — لا يُرسل شيء، ويُستعمل البديل المحلي إن وُجد.
library;

import 'package:shared_preferences/shared_preferences.dart';

enum AiConsent { ask, allow, local }

class AiConsentService {
  AiConsentService._();

  static const _prefix = 'ai_consent_';
  static final Map<String, AiConsent> _cache = {};

  static AiConsent parse(String? v) => switch (v) {
        'allow' => AiConsent.allow,
        'local' => AiConsent.local,
        _ => AiConsent.ask,
      };

  static String label(AiConsent c) => switch (c) {
        AiConsent.ask => 'يسألك أولاً',
        AiConsent.allow => 'السحابي مسموح',
        AiConsent.local => 'على جهازك فقط',
      };

  /// القيمة المحفوظة (متزامنة بعد أول تحميل)
  static AiConsent cached(String conversationId) => _cache[conversationId] ?? AiConsent.ask;

  static Future<AiConsent> get(String conversationId) async {
    final c = _cache[conversationId];
    if (c != null) return c;
    try {
      final p = await SharedPreferences.getInstance();
      return _cache[conversationId] = parse(p.getString('$_prefix$conversationId'));
    } catch (_) {
      return AiConsent.ask;
    }
  }

  static Future<void> set(String conversationId, AiConsent c) async {
    _cache[conversationId] = c;
    try {
      final p = await SharedPreferences.getInstance();
      if (c == AiConsent.ask) {
        await p.remove('$_prefix$conversationId');
      } else {
        await p.setString('$_prefix$conversationId', c.name);
      }
    } catch (_) {}
  }

  /// للاختبارات
  static void debugReset() => _cache.clear();
}
