import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/chats/services/smart_guard_service.dart';

GuardKind? k(String s) => SmartGuardService.analyze(s)?.kind;

void main() {
  group('الحارس الذكي: ينبّه', () {
    final cases = <String, GuardKind>{
      'السلام عليكم، وصلك كود برسالة بالغلط ارسله لي ضروري': GuardKind.otp,
      'أرسل لي رمز التحقق اللي جاك': GuardKind.otp,
      'Hi, I sent you a 6 digit code by mistake, can you send the code back?': GuardKind.otp,
      'please share the OTP with me': GuardKind.otp,
      'عطني الرقم السري للبطاقة عشان نحدث بياناتك': GuardKind.credentials,
      'تحديث حسابك هنا https://alrajhi-update.com/login': GuardKind.fakeLink,
      'login: http://paypa1.com/secure': GuardKind.fakeLink,
      'افتح http://192.168.4.20/absher': GuardKind.fakeLink,
      'https://xn--pple-43d.com': GuardKind.fakeLink,
      'معك فريق الدعم الفني، سيتم إيقاف حسابك، أرسل اسمك': GuardKind.impersonation,
      'مبروك فزت بجائزة نقدية! استلمها من الرابط winprize.top/x': GuardKind.prize,
      'يا أخوي حول لي 2000 بسرعة ولا تقول لأحد': GuardKind.money,
      'شوف هذا bit.ly/3abcd': GuardKind.suspiciousLink,
    };
    cases.forEach((text, kind) {
      test(text, () => expect(k(text), kind));
    });
  });

  group('الحارس الذكي: يصمت على الكلام العادي', () {
    for (final t in [
      'ارسل الكود على GitHub عشان أراجعه',
      'وش رقم جوالك الجديد؟',
      'https://www.alrajhibank.com.sa/ar/personal',
      'شوف https://github.com/CTO-DRS/wasl-chat',
      'حولت لك المبلغ أمس، تأكد',
      'مبروك التخرج! فزت بالمركز الأول؟',
      'pineapple.com is a cool site',
      'cto.drs@gmail.com',
      'stackoverflow.com/questions/1',
      'نلتقي الساعة 9 إن شاء الله',
      'login.microsoft.com',
    ]) {
      test(t, () => expect(SmartGuardService.analyze(t), isNull));
    }
  });

  test('ردود آمنة بدل «تمام» لطلب الرمز', () {
    final v = SmartGuardService.analyze('أرسل لي رمز التحقق اللي جاك')!;
    expect(SmartGuardService.safeReplies(v.kind), contains('لا أشارك الرموز مع أحد'));
  });
}
