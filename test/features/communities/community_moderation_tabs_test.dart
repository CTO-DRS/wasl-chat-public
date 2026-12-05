import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wasl_chat/features/communities/screens/community_moderation_screen.dart';
import 'package:wasl_chat/shared/theme.dart';

import '../../support/fake_session.dart';
import '../../support/render_harness.dart';

/// انهيار حقيقي وُجد في التدقيق: طول TabController (6) لا يطابق عدد التبويبات (7)
/// بعد إضافة تبويب «مقترحات البوتات».
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRenderFonts();
    await initFakeSupabaseSession();
  });

  testWidgets('شاشة إشراف المجتمع: عدد التبويبات يطابق المتحكم بلا استثناء', (
    tester,
  ) async {
    ignoreGlassTileAsserts();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      renderHarness(
        const CommunityModerationScreen(
          communityId: 'k1',
          communityName: 'مجتمع',
          myRole: 'owner',
        ),
        WaslTheme.dark,
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(Tab), findsNWidgets(7));
  });
}
