import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wasl_chat/features/ai/services/ai_consent_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AiConsentService.debugReset();
  });
  test('الافتراضي يسأل، ويُحفظ الاختيار لكل محادثة', () async {
    expect(await AiConsentService.get('c1'), AiConsent.ask);
    await AiConsentService.set('c1', AiConsent.local);
    await AiConsentService.set('c2', AiConsent.allow);
    AiConsentService.debugReset();
    expect(await AiConsentService.get('c1'), AiConsent.local);
    expect(await AiConsentService.get('c2'), AiConsent.allow);
    expect(await AiConsentService.get('c3'), AiConsent.ask);
    await AiConsentService.set('c1', AiConsent.ask);
    AiConsentService.debugReset();
    expect(await AiConsentService.get('c1'), AiConsent.ask);
  });
  test('التسميات', () {
    expect(AiConsentService.label(AiConsent.local), 'على جهازك فقط');
    expect(AiConsentService.parse('x'), AiConsent.ask);
  });
}
