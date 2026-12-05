/// الحارس الذكي (2026-12): كشف الاحتيال **على الجهاز بالكامل**.
///
/// يقرأ نص الرسالة الواردة بعد فك تشفيرها على هاتف المستخدم فقط، ويعيد
/// تنبيهاً واحداً (الأخطر) إن وجد: طلب رمز تحقق، طلب كلمة مرور، رابط مزيّف
/// أو مريب، انتحال جهة رسمية، جائزة وهمية، أو طلب تحويل أموال مستعجل.
///
/// الصدق التصميمي: قواعد عربية/إنجليزية مكتوبة وقابلة للاختبار — لا نموذج
/// لغة ولا شبكة ولا تخزين على الخادم. قد يخطئ؛ لذلك التنبيه نصيحة لا حجب،
/// ويستطيع المستخدم إخفاءه للرسالة أو تعطيل الحارس كلياً.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:wasl_chat/features/ai/services/local_ai_service.dart';

enum GuardKind { otp, credentials, fakeLink, impersonation, prize, money, suspiciousLink }

enum GuardLevel { caution, danger }

@immutable
class GuardVerdict {
  const GuardVerdict(this.kind, this.level, this.title, this.advice, {this.detail});
  final GuardKind kind;
  final GuardLevel level;

  /// سطر قصير في الفقاعة
  final String title;

  /// النصيحة العملية في ورقة التفاصيل
  final String advice;

  /// ما الذي أثار التنبيه (مثل النطاق المريب)
  final String? detail;
}

class SmartGuardService {
  SmartGuardService._();

  static final ValueNotifier<bool> enabled = ValueNotifier(true);
  static final ValueNotifier<Set<String>> dismissed = ValueNotifier(<String>{});

  static const _kEnabled = 'smart_guard_enabled';
  static const _kDismissed = 'smart_guard_dismissed';
  static const _storage = FlutterSecureStorage();
  static bool _loaded = false;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final e = await _storage.read(key: _kEnabled);
      if (e != null) enabled.value = e != 'false';
      final d = await _storage.read(key: _kDismissed);
      if (d != null && d.isNotEmpty) dismissed.value = d.split(',').toSet();
    } catch (e) {
      debugPrint('[guard] تحميل الإعداد: $e');
    }
  }

  static Future<void> setEnabled(bool v) async {
    enabled.value = v;
    try {
      await _storage.write(key: _kEnabled, value: '$v');
    } catch (_) {}
  }

  /// «ليست احتيالاً» لرسالة بعينها — محلياً فقط، بسقف 300 رسالة
  static Future<void> dismiss(String messageId) async {
    final next = {...dismissed.value, messageId};
    final list = next.toList();
    if (list.length > 300) list.removeRange(0, list.length - 300);
    dismissed.value = list.toSet();
    try {
      await _storage.write(key: _kDismissed, value: list.join(','));
    } catch (_) {}
  }

  /// ردود مقترحة آمنة بدل الردود المعتادة حين تكون الرسالة خطرة
  static List<String> safeReplies(GuardKind k) => switch (k) {
        GuardKind.otp || GuardKind.credentials => const [
            'لا أشارك الرموز مع أحد',
            'سأتصل بك أولاً لأتأكد',
          ],
        GuardKind.money => const ['سأتصل بك أولاً لأتأكد'],
        _ => const ['لن أفتح هذا الرابط', 'سأتواصل مع الجهة من تطبيقها الرسمي'],
      };

  // ---------- القواعد ----------

  static final _cache = <int, GuardVerdict?>{};

  /// الأخطر أولاً. null = لا شيء.
  static GuardVerdict? analyze(String text) {
    if (text.length < 6 || text.length > 4000) return null;
    final key = text.hashCode;
    if (_cache.containsKey(key)) return _cache[key];
    final v = _analyze(text);
    if (_cache.length > 500) _cache.clear();
    _cache[key] = v;
    return v;
  }

  static bool _any(String s, List<String> words) => words.any(s.contains);

  // أفعال الطلب: أرسل، ابعث، عطني، شاركني، وش/ايش، اكتب، قول…
  static const _askAr = [
    'ارسل', 'ارسلي', 'ارسله', 'ابعث', 'ابعثي', 'ابعته', 'عطني', 'اعطني', 'اعطيني',
    'شاركني', 'وش', 'ايش', 'اكتب', 'قول', 'قلي', 'قل لي', 'اعطنا', 'زودني', 'حط',
    'وصلك', 'جاك', 'جاتك', 'وصلتك',
  ];
  static const _askEn = [
    'send', 'share', 'give me', 'tell me', 'what is the', "what's the", 'forward',
    'read me', 'type the',
  ];
  // رموز صريحة: تكفي مع فعل طلب
  static const _otpStrongAr = [
    'رمز التحقق', 'رمز التفعيل', 'كود التفعيل', 'كود التحقق', 'رقم التحقق',
    'رمز الدخول', 'كود الدخول', 'الرقم السري المؤقت', 'رمز التاكيد', 'كود التاكيد',
  ];
  static const _otpStrongEn = [
    'otp', 'verification code', 'security code', 'one-time', 'one time code',
    'login code', 'sms code', 'confirmation code',
  ];
  // رموز عامة («الكود») تحتاج قرينة أنه وصل برسالة — حتى لا ننبّه على «ارسل الكود» البرمجي
  static const _otpWeakAr = ['الكود', 'الرمز', 'كود', 'رمز', 'الرقم', 'الارقام'];
  static const _otpWeakEn = ['the code', 'code', 'digits'];
  static const _otpHintAr = [
    'وصلك', 'جاك', 'جاتك', 'وصلتك', 'اللي وصل', 'الي وصل', 'جوالك',
    'بالغلط', 'بالخطا', 'ارسلته لك', 'ارسلناه', '6 ارقام', 'ستة ارقام', '4 ارقام',
  ];
  static const _otpHintEn = [
    'you received', 'you got', 'sent to you', 'sent you', 'text message', 'sms',
    'by mistake', 'your phone', '6 digits', 'six digits',
  ];
  static const _credAr = [
    'كلمه المرور', 'كلمه السر', 'الرقم السري', 'الباسورد', 'الباسوورد',
    'رقم البطاقه', 'رمز cvv', 'ال cvv', 'الرقم الموجود خلف البطاقه', 'الرقم السري للبطاقه',
  ];
  static const _credEn = ['password', 'passcode', 'pin code', 'your pin', 'cvv', 'card number'];

  static const _moneyAr = [
    'حول', 'تحويل', 'ارسل مبلغ', 'ابعث مبلغ', 'سلفني', 'سلفه', 'فلوس', 'مبلغ',
    'بطاقه شحن', 'بطاقات شحن', 'ايتونز', 'stc pay', 'بطاقه سوا', 'رصيد',
  ];
  static const _moneyEn = ['transfer', 'wire', 'send money', 'gift card', 'itunes card', 'crypto', 'usdt', 'bitcoin'];
  static const _urgentAr = ['بسرعه', 'ضروري', 'عاجل', 'الحين', 'الان', 'فورا', 'مستعجل', 'لا تقول لاحد', 'لا تخبر'];
  static const _urgentEn = ['urgent', 'asap', 'right now', 'immediately', 'quickly', "don't tell", 'today only'];

  static const _impAr = [
    'من البنك', 'من الدعم الفني', 'خدمه العملاء', 'من ابشر', 'من وزاره', 'من الجوازات',
    'من المرور', 'من ادارة', 'من اداره', 'فريق الدعم', 'فريق وصل', 'من شركه stc',
    'سيتم ايقاف حسابك', 'سيتم تعليق حسابك', 'سيتم اغلاق حسابك', 'حسابك موقوف',
    'تحديث بياناتك', 'حدث بياناتك', 'لتفادي ايقاف',
  ];
  static const _impEn = [
    'from the bank', 'support team', 'customer service', 'security team',
    'your account will be suspended', 'account has been locked', 'verify your account',
    'update your details', 'unusual activity',
  ];
  static const _prizeAr = ['مبروك فزت', 'لقد فزت', 'ربحت', 'فزت بجائزه', 'جائزه نقديه', 'سحب الجوائز', 'استلم جائزتك'];
  static const _prizeEn = ['you won', 'you have won', 'congratulations you', 'claim your prize', 'free iphone', 'winner'];

  /// نطاقات رسمية لعلامات يكثر انتحالها (المطابقة على النطاق المسجّل)
  static const Map<String, List<String>> _brands = {
    'alrajhi': ['alrajhibank.com.sa'],
    'rajhi': ['alrajhibank.com.sa'],
    'alahli': ['alahli.com'],
    'snb': ['alahli.com'],
    'riyadbank': ['riyadbank.com'],
    'stcpay': ['stcpay.com.sa'],
    'stc': ['stc.com.sa', 'stcpay.com.sa'],
    'absher': ['absher.sa', 'moi.gov.sa'],
    'tawakkalna': ['tawakkalna.sdaia.gov.sa', 'sdaia.gov.sa'],
    'paypal': ['paypal.com'],
    'apple': ['apple.com', 'icloud.com'],
    'icloud': ['icloud.com', 'apple.com'],
    'google': ['google.com', 'google.com.sa', 'goo.gl', 'youtube.com'],
    'whatsapp': ['whatsapp.com', 'wa.me'],
    'telegram': ['telegram.org', 't.me'],
    'instagram': ['instagram.com'],
    'facebook': ['facebook.com', 'fb.com'],
    'microsoft': ['microsoft.com', 'live.com', 'office.com'],
    'netflix': ['netflix.com'],
    'amazon': ['amazon.com', 'amazon.sa', 'amazon.ae'],
    'aramex': ['aramex.com'],
    'smsa': ['smsaexpress.com'],
    'dhl': ['dhl.com'],
    'spl': ['splonline.com.sa'],
    'binance': ['binance.com'],
    'wasl': ['waslchat.app'],
  };

  static const _badTlds = {
    'xyz', 'top', 'tk', 'ml', 'ga', 'cf', 'gq', 'click', 'zip', 'mov', 'icu',
    'rest', 'cam', 'live', 'buzz', 'cyou', 'sbs', 'support', 'help',
  };
  static const _shorteners = {
    'bit.ly', 'tinyurl.com', 'cutt.ly', 'is.gd', 'rb.gy', 'shorturl.at', 't.co',
    'rebrand.ly', 'ow.ly', 'tiny.cc', 's.id',
  };

  static final _url = RegExp(
      r'((https?://)?([a-z0-9\-]+\.)+[a-z]{2,24}|https?://\d{1,3}(\.\d{1,3}){3})(:\d+)?(/[^\s]*)?',
      caseSensitive: false);

  static GuardVerdict? _analyze(String raw) {
    final lower = raw.toLowerCase();
    final ar = LocalAiService.normalize(raw);

    final asks = _any(ar, _askAr) || _any(lower, _askEn);

    // 1) طلب رمز تحقق — الأخطر في الخليج (سرقة حسابات واتساب وأبشر)
    final otpStrong = _any(ar, _otpStrongAr) || _any(lower, _otpStrongEn);
    final otpWeak = (_any(ar, _otpWeakAr) || _any(lower, _otpWeakEn)) &&
        (_any(ar, _otpHintAr) || _any(lower, _otpHintEn));
    if (asks && (otpStrong || otpWeak)) {
      return const GuardVerdict(
        GuardKind.otp,
        GuardLevel.danger,
        'يطلب رمز تحقق',
        'لا ترسل رمز التحقق لأي أحد، حتى لو كان صديقاً أو ادعى أنه أُرسل لك بالخطأ. '
            'من يملك الرمز يستطيع الاستيلاء على حسابك.',
      );
    }

    // 2) طلب كلمة مرور أو بيانات بطاقة
    if (asks && (_any(ar, _credAr) || _any(lower, _credEn))) {
      return const GuardVerdict(
        GuardKind.credentials,
        GuardLevel.danger,
        'يطلب كلمة مرور أو بيانات بطاقة',
        'لا جهة موثوقة تطلب كلمة مرورك أو رقم بطاقتك في محادثة. لا ترسلها.',
      );
    }

    // 3) الروابط
    final link = _checkLinks(raw);
    final impersonating = _any(ar, _impAr) || _any(lower, _impEn);
    if (link != null && link.level == GuardLevel.danger) return link;

    // 4) انتحال جهة رسمية (أقوى مع رابط)
    if (impersonating && (link != null || asks)) {
      return GuardVerdict(
        GuardKind.impersonation,
        GuardLevel.danger,
        'قد تكون جهة منتحَلة',
        'الجهات الرسمية لا تراسلك هنا لتطلب بياناتك أو تهدد بإيقاف حسابك. '
            'تواصل معها من تطبيقها أو موقعها الرسمي مباشرة.',
        detail: link?.detail,
      );
    }

    // 5) جائزة وهمية
    if (_any(ar, _prizeAr) || _any(lower, _prizeEn)) {
      if (link != null || asks || _any(ar, _moneyAr) || _any(lower, _moneyEn)) {
        return const GuardVerdict(
          GuardKind.prize,
          GuardLevel.danger,
          'جائزة على الأغلب وهمية',
          'الجوائز الحقيقية لا تطلب رسوماً أو بيانات أو الضغط على رابط. تجاهلها.',
        );
      }
    }

    // 6) تحويل أموال مستعجل (احتيال «صديق تغيّر رقمه»)
    final money = _any(ar, _moneyAr) || _any(lower, _moneyEn);
    final urgent = _any(ar, _urgentAr) || _any(lower, _urgentEn);
    if (money && urgent && asks) {
      return const GuardVerdict(
        GuardKind.money,
        GuardLevel.caution,
        'طلب مال مستعجل',
        'قبل أي تحويل، اتصل بالشخص صوتياً من رقمه المعروف وتأكد أنه هو.',
      );
    }

    return link;
  }

  /// مسافة تحرير صغيرة لكشف paypa1 وalrajhibank-sa
  static int _lev(String a, String b) {
    if ((a.length - b.length).abs() > 2) return 3;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
      }
      prev = cur;
    }
    return prev[b.length];
  }

  static String _registered(String host) {
    final parts = host.split('.');
    if (parts.length <= 2) return host;
    // نطاقات بلاحقتين مثل com.sa وgov.sa
    final two = '${parts[parts.length - 2]}.${parts.last}';
    const sld = {'com.sa', 'gov.sa', 'net.sa', 'org.sa', 'edu.sa', 'co.uk', 'com.eg', 'co.ae'};
    if (sld.contains(two) && parts.length >= 3) {
      return parts.sublist(parts.length - 3).join('.');
    }
    return two;
  }

  static GuardVerdict? _checkLinks(String raw) {
    GuardVerdict? best;
    for (final m in _url.allMatches(raw)) {
      var u = m.group(0)!;
      if (!u.contains('.') ) continue;
      if (!u.startsWith('http')) u = 'https://$u';
      final uri = Uri.tryParse(u);
      final host = uri?.host.toLowerCase() ?? '';
      if (host.isEmpty) continue;
      // بريد إلكتروني لا رابط
      final start = m.start;
      if (start > 0 && raw[start - 1] == '@') continue;

      GuardVerdict v(GuardLevel l, String t, String a) =>
          GuardVerdict(l == GuardLevel.danger ? GuardKind.fakeLink : GuardKind.suspiciousLink, l, t, a,
              detail: host);

      if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host)) {
        return v(GuardLevel.danger, 'رابط برقم IP بدل اسم موقع',
            'المواقع الحقيقية لا تستخدم أرقاماً بدل أسمائها. لا تفتحه ولا تُدخل فيه بيانات.');
      }
      if (host.split('.').any((p) => p.startsWith('xn--'))) {
        return v(GuardLevel.danger, 'رابط بحروف متنكرة',
            'اسم الموقع مكتوب بحروف تشبه حروفاً أخرى لتقليد موقع معروف.');
      }
      final reg = _registered(host);
      final regName = reg.split('.').first;
      final tld = host.split('.').last;
      for (final e in _brands.entries) {
        final official = e.value.any((d) => host == d || host.endsWith('.$d'));
        if (official) continue;
        final labels = host.split(RegExp(r'[.\-]'));
        final mentions = labels.any((l) =>
            l == e.key ||
            (e.key.length >= 6 && l.startsWith(e.key)));
        final lookalike = regName.length >= 4 &&
            e.value.any((d) {
              final n = d.split('.').first;
              final dist = _lev(regName, n);
              return n.length >= 5 && dist > 0 && dist <= (n.length >= 8 ? 2 : 1);
            });
        if (mentions || lookalike) {
          return v(GuardLevel.danger, 'رابط يقلّد ${_brandLabel(e.key)}',
              'هذا ليس الموقع الرسمي (${e.value.first}). لا تُدخل فيه أي بيانات.');
        }
      }
      if (_badTlds.contains(tld)) {
        best ??= v(GuardLevel.caution, 'رابط بنطاق كثير الاستخدام في الاحتيال',
            'افتحه فقط إن كنت تعرف المرسل وتتوقع الرابط.');
      } else if (_shorteners.contains(host)) {
        best ??= v(GuardLevel.caution, 'رابط مختصر يخفي وجهته',
            'لا تعرف إلى أين يأخذك. اسأل المرسل عن الرابط الكامل.');
      }
    }
    return best;
  }

  static String _brandLabel(String k) => const {
        'alrajhi': 'مصرف الراجحي',
        'rajhi': 'مصرف الراجحي',
        'alahli': 'البنك الأهلي',
        'snb': 'البنك الأهلي',
        'riyadbank': 'بنك الرياض',
        'stcpay': 'STC Pay',
        'stc': 'STC',
        'absher': 'أبشر',
        'tawakkalna': 'توكلنا',
        'wasl': 'وصل',
        'spl': 'سبل',
      }[k] ??
      k[0].toUpperCase() + k.substring(1);
}
