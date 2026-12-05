/// فحص ما قبل الإرسال (2026-12) — على الجهاز فقط، لا يمنع ولا يرسل شيئاً.
///
/// ينبّه مرة واحدة قبل الإرسال حين:
/// - تذكر مرفقاً («أرفقت لك»، «see attached») والرسالة نص فقط.
/// - تحتوي الرسالة رقم بطاقة صحيحاً (فحص Luhn) أو آيبان سعودياً.
/// القرار للمستخدم دائماً: «أرسل كما هي» أو «عدّل».
library;

import 'package:wasl_chat/features/chats/services/adaptive_actions.dart';
import 'package:wasl_chat/features/ai/services/local_ai_service.dart';

enum SendCheckKind { missingAttachment, cardNumber, iban }

class SendCheck {
  const SendCheck(this.kind, this.title, this.body);
  final SendCheckKind kind;
  final String title;
  final String body;
}

class SendCheckService {
  SendCheckService._();

  static const _attachAr = [
    'ارفقت', 'مرفق', 'المرفق', 'بالمرفق', 'مرفقه', 'ارسلت لك الملف',
    'هذا الملف', 'شوف الملف', 'الملف المرفق', 'الصوره المرفقه', 'ارفق لك',
  ];
  static const _attachEn = ['attached', 'see attachment', 'find attached', 'attaching'];

  static bool _luhn(String d) {
    var sum = 0;
    var alt = false;
    for (var i = d.length - 1; i >= 0; i--) {
      var n = d.codeUnitAt(i) - 48;
      if (alt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  static SendCheck? check(String text) {
    final t = AdaptiveActions.latinDigits(text);
    // بطاقة: 13–19 رقماً متصلة أو مفصولة بمسافات/شرطات، وتجتاز Luhn
    for (final m in RegExp(r'(?<!\d)(?:\d[ -]?){12,18}\d(?!\d)').allMatches(t)) {
      final d = m.group(0)!.replaceAll(RegExp(r'[ -]'), '');
      if (d.length >= 13 && d.length <= 19 && !d.startsWith('0') && _luhn(d)) {
        return const SendCheck(SendCheckKind.cardNumber, 'هذا يبدو رقم بطاقة',
            'من يملك رقم بطاقتك قد يستخدمه. أرسله فقط لمن تثق به تماماً.');
      }
    }
    if (RegExp(r'\bSA\s?\d{2}(?:\s?\w{4}){5}\b', caseSensitive: false).hasMatch(t)) {
      return const SendCheck(SendCheckKind.iban, 'هذا رقم آيبان',
          'تأكد أنك ترسله للشخص الصحيح، فالآيبان يكفي لطلب تحويلات باسمك.');
    }
    final n = LocalAiService.normalize(text);
    if (_attachAr.any(n.contains) || _attachEn.any(text.toLowerCase().contains)) {
      return const SendCheck(SendCheckKind.missingAttachment, 'ذكرت مرفقاً ولم ترفقه',
          'الرسالة نص فقط. أرفق الملف أولاً أو أرسلها كما هي.');
    }
    return null;
  }
}
