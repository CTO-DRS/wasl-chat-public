// مسح التدقيق: يرسم كل شاشة قابلة للإنشاء بلا خلفية ويسجّل الاستثناءات/الفيضان
// ويحفظ لقطة. تشغيل يدوي: flutter test --update-goldens tool/audit/audit_sweep_test.dart
import 'package:flutter/services.dart';
import 'package:wasl_chat/services/start_sheet_planner.dart';
import 'package:wasl_chat/widgets/start_sheet.dart';
import 'package:wasl_chat/widgets/common.dart' show WaslFab;
import 'dart:convert';
import 'dart:io';


import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wasl_chat/services/live_bar_service.dart';
import 'package:wasl_chat/screens/about_developer_screen.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:wasl_chat/screens/ai_screen.dart';
import 'package:wasl_chat/screens/app_studio_screen.dart';
import 'package:wasl_chat/screens/ask_wasl_screen.dart';
import 'package:wasl_chat/screens/auth_screen.dart';
import 'package:wasl_chat/screens/backup_export_screen.dart';
import 'package:wasl_chat/screens/beta_screen.dart';
import 'package:wasl_chat/screens/bots_screen.dart';
import 'package:wasl_chat/screens/business_replies_screen.dart';
import 'package:wasl_chat/screens/calls_history_screen.dart';
import 'package:wasl_chat/screens/channels_screen.dart';
import 'package:wasl_chat/screens/chat_studio_screen.dart';
import 'package:wasl_chat/screens/chat_screen.dart';
import 'package:wasl_chat/screens/chats_screen.dart';
import 'package:wasl_chat/screens/communities_screen.dart';
import 'package:wasl_chat/screens/create_group_screen.dart';
import 'package:wasl_chat/screens/feedback_screen.dart';
import 'package:wasl_chat/screens/hijri_occasions_screen.dart';
import 'package:wasl_chat/screens/group_info_screen.dart';
import 'package:wasl_chat/screens/contact_screen.dart';
import 'package:wasl_chat/screens/community_screen.dart';
import 'package:wasl_chat/screens/community_events_screen.dart';
import 'package:wasl_chat/screens/community_calendar_screen.dart';
import 'package:wasl_chat/screens/community_moderation_screen.dart';
import 'package:wasl_chat/screens/verify_qr_screen.dart';
import 'package:wasl_chat/screens/admin_screen.dart';
import 'package:wasl_chat/screens/shield_admin_screen.dart';
import 'package:wasl_chat/screens/e2e_key_screen.dart';
import 'package:wasl_chat/screens/call_screen.dart';
import 'package:wasl_chat/services/call_service.dart';
import 'package:wasl_chat/services/call_logic.dart';
import 'package:wasl_chat/services/e2e_service.dart';
import 'package:wasl_chat/screens/voice_room_screen.dart';
import 'package:wasl_chat/screens/image_editor_screen.dart';
import 'package:wasl_chat/services/locale_service.dart';
import 'package:wasl_chat/widgets/profile_header.dart';
import 'package:wasl_chat/services/voice_commands_service.dart';
import 'package:wasl_chat/screens/media_gallery_screen.dart';
import 'package:wasl_chat/services/voice_room_service.dart';
import 'package:wasl_chat/screens/home_screen.dart';
import 'package:wasl_chat/screens/key_log_screen.dart';
import 'package:wasl_chat/screens/linked_devices_screen.dart';
import 'package:wasl_chat/screens/new_chat_screen.dart';
import 'package:wasl_chat/screens/profile_screen.dart';
import 'package:wasl_chat/screens/security_screens.dart';
import 'package:wasl_chat/screens/settings_screen.dart';
import 'package:wasl_chat/screens/shield_screen.dart';
import 'package:wasl_chat/screens/starred_screen.dart';
import 'package:wasl_chat/screens/unified_search_screen.dart';
import 'package:wasl_chat/screens/voice_studio_screen.dart';
import 'package:wasl_chat/screens/welcome_screen.dart';
import 'package:wasl_chat/theme.dart';

import '../../test/support/fake_session.dart';
import '../../test/support/render_harness.dart';

// صورة PNG صغيرة صالحة للمحرر
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAFklEQVR4nGP8z8Dwn4EIwESMolGFGAAAZxEBCj0CNk4AAAAASUVORK5CYII=',
);

bool _liveShot = false;

void main() {
  final screens = <String, Widget Function()>{
    'about_developer': () => const AboutDeveloperScreen(bannerAutoPlay: false),
    'ai': () => const AiScreen(),
    'app_studio': () => const AppStudioScreen(),
    'ask_wasl': () => const AskWaslScreen(),
    'auth': () => const AuthScreen(),
    'backup_export': () => const BackupExportScreen(),
    'beta': () => const BetaScreen(),
    'bots': () => const BotsScreen(),
    'business_replies': () => const BusinessRepliesScreen(),
    'calls_history': () => const CallsHistoryScreen(),
    'channels': () => const ChannelsScreen(),
    'chat_studio': () =>
        const ChatStudioScreen(conversationId: 'c1', title: 'محادثة تجريبية'),
    'chats': () => const ChatsScreen(),
    'chats_menu': () => const ChatsScreen(),
    'group_info': () =>
        const GroupInfoScreen(conversationId: 'c2', title: 'العائلة'),
    'contact': () =>
        const ContactScreen(otherId: 'u2', conversationId: 'c1', title: 'سارة'),
    'community': () => const CommunityScreen(
      communityId: 'k1',
      name: 'مجتمع وصل',
      role: 'owner',
    ),
    'community_events': () => const CommunityEventsScreen(
      communityId: 'k1',
      communityName: 'مجتمع وصل',
      myRole: 'owner',
    ),
    'community_calendar': () => const CommunityCalendarScreen(
      communityId: 'k1',
      communityName: 'مجتمع وصل',
    ),
    'community_moderation': () => const CommunityModerationScreen(
      communityId: 'k1',
      communityName: 'مجتمع وصل',
      myRole: 'owner',
    ),
    'verify_qr': () => const VerifyQrScreen(otherUserId: 'u2'),
    'admin': () => const AdminScreen(),
    'shield_admin': () => const ShieldAdminScreen(),
    'e2e_backup': () => const E2eKeyScreen(state: E2eKeyState.needsBackup),
    'e2e_restore': () => const E2eKeyScreen(state: E2eKeyState.needsRestore),
    'e2e_reset': () => const E2eKeyScreen(state: E2eKeyState.needsReset),
    'e2e_ready': () => const E2eKeyScreen(state: E2eKeyState.ready),
    'call_voice_in': () => CallScreen(
      session: CallSession(
        callId: 'x1',
        conversationId: 'c1',
        kind: CallKind.voice,
        role: CallRole.callee,
        peerId: 'u2',
        peerName: 'سارة',
      ),
    ),
    'call_video_out': () => CallScreen(
      session: CallSession(
        callId: 'x2',
        conversationId: 'c1',
        kind: CallKind.video,
        role: CallRole.caller,
        peerId: 'u2',
        peerName: 'سارة',
      ),
    ),
    'voice_room': () => VoiceRoomScreen(
      session: VoiceRoomSession(
        conversationId: 'c2',
        title: 'العائلة',
        meId: 'u1',
        meName: 'أنا',
      ),
    ),
    'image_editor': () => ImageEditorScreen(bytes: _png, fileName: 'صورة.png'),
    'media_gallery': () => const MediaGalleryScreen(
      conversationId: 'c1',
      title: 'سارة',
      isGroup: false,
      isChannel: false,
      encrypted: true,
    ),
    'sheet_profile_edit': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: ProfileEditSheet(
          initialName: 'راشد',
          initialBio: 'مطوّر',
          onSave: (r) async => null,
        ),
      ),
    ),
    'sheet_qr': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: DeveloperQrSheet(
          link: DeveloperLink('web', 'الموقع', 'Website', FontAwesomeIcons.globe,
              const Color(0xFF6C63FF), 'https://cto-drs.com'),
          ar: true,
        ),
      ),
    ),
    'sheet_bot_details': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: BotDetailsSheet(
          bot: const {
            'id': 'b1',
            'name': 'مساعد المتجر',
            'username': 'store_bot',
            'token_tail': 'a1b2',
            'description': 'يرد على أسئلة العملاء',
            'created_at': '2026-12-01T10:00:00Z',
            'is_active': true,
            'webhook_url': 'https://example.com/hook',
            'webhook_secret': 'secret123',
          },
          onChanged: () {},
          onAddToChat: () {},
          onOpenChat: () {},
        ),
      ),
    ),
    'sheet_add_members': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: AddMembersSheet(exclude: const {}),
      ),
    ),
    'sheet_invite': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: InviteSheet(
          code: 'AB12CD34',
          onRegenerate: () async {},
          onRevoke: () async {},
        ),
      ),
    ),
    'sheet_start': () => const _StartHarness(),
    'sheet_start_typing': () => const _StartHarness(),
    'sheet_voice_commands': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: VoiceCommandsSheet(onCommand: (c) {}),
      ),
    ),
    'chat_dm': () =>
        const ChatScreen(conversationId: 'c1', title: 'سارة', otherId: 'u2'),
    'chat_magic': () =>
        const ChatScreen(conversationId: 'c1', title: 'سارة', otherId: 'u2'),
    'chat_magic_ar': () =>
        const ChatScreen(conversationId: 'c1', title: 'سارة', otherId: 'u2'),
    'chat_consent': () =>
        const ChatScreen(conversationId: 'c1', title: 'سارة', otherId: 'u2'),
    'chat_live': () =>
        const ChatScreen(conversationId: 'c1', title: 'سارة', otherId: 'u2'),
    'chat_nokey': () => const ChatScreen(
        conversationId: 'c1', title: 'سارة', otherId: 'u2', encrypted: true),
    'chat_missed': () =>
        const ChatScreen(conversationId: 'c1', title: 'سارة', otherId: 'u2'),
    'chat_group': () =>
        const ChatScreen(conversationId: 'c2', title: 'العائلة', isGroup: true),
    'chat_channel': () => const ChatScreen(
      conversationId: 'c3',
      title: 'قناة وصل',
      isChannel: true,
      canPost: false,
    ),
    'communities': () => const CommunitiesScreen(),
    'create_group': () => const CreateGroupScreen(),
    'feedback': () => const FeedbackScreen(),
    'hijri': () => const HijriOccasionsScreen(),
    'home': () => const HomeScreen(),
    'key_log': () => const KeyLogScreen(),
    'linked_devices': () => const LinkedDevicesScreen(),
    'new_chat': () => const NewChatScreen(),
    'profile': () => const ProfileScreen(),
    'two_factor': () => const TwoFactorScreen(),
    'settings': () => const SettingsScreen(),
    'shield': () => const ShieldScreen(),
    'starred': () => const StarredScreen(),
    'unified_search': () => const UnifiedSearchScreen(),
    'voice_studio': () => const VoiceStudioScreen(),
    'welcome': () => WelcomeScreen(onDone: () async {}),
  };
  final lang = Platform.environment['AUDIT_LANG'] ?? 'ar';
  final ltr = Platform.environment['AUDIT_LTR'] == '1' || lang != 'ar';
  final report = StringBuffer();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRenderFonts();
    // إضافة التسجيل الصوتي بلا منصة في الاختبار: نرد بلا شيء حتى ترسم المحادثة
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'), (c) async => null);
    final now = DateTime.now();
    String ago(int m) => now.subtract(Duration(minutes: m)).toUtc().toIso8601String();
    Map<String, dynamic> row(String id, String title, String last, int min,
            {int unread = 0, bool group = false, bool pinned = false,
            bool muted = false, bool verified = false, bool bot = false}) =>
        {
          'conversation_id': id, 'title': title, 'last_message': last,
          'last_at': ago(min), 'last_type': 'text', 'unread': unread,
          'is_group': group, 'pinned': pinned, 'muted': muted,
          'archived': false, 'verified': verified, 'is_bot': bot,
          'official': false, 'other_id': group ? null : 'u_$id', 'avatar_url': null,
        };
    Map<String, dynamic> msg(String id, String from, String text, int min,
            {String? reply}) =>
        {
          'id': id, 'conversation_id': 'c1', 'sender_id': from,
          'content': text, 'type': 'text', 'created_at': ago(min),
          'reply_to': reply, 'deleted_at': null, 'edited_at': null,
        };
    final fakeMsgs = <Map<String, dynamic>>[
      msg('m1', 'u2', 'السلام عليكم، كيف حالك؟', 50),
      msg('m2', 'u2', 'وصلتك الصور أمس؟', 49),
      msg('m3', 'u1', 'وعليكم السلام، بخير الحمد لله', 40),
      msg('m4', 'u1', 'إيه وصلت، تجنن 😍', 40),
      msg('m5', 'u1', 'متى نتقابل؟', 39),
      msg('m6', 'u2', 'تمام، نتقابل الساعة خمسة عند المقهى المعتاد إن شاء الله', 5, reply: 'm5'),
      msg('m6b', 'u2', 'وهذا رقمي الجديد ٠٥٥١٢٣٤٥٦٧', 4),
      msg('m7', 'u1', 'See you then 👍', 3),
      // الحارس الذكي: رسالتا احتيال واردتان لرؤية التنبيه داخل الفقاعة
      msg('m8', 'u2', 'وصلك كود برسالة بالغلط، ارسله لي ضروري', 2),
      msg('m9', 'u2', 'حدّث بياناتك قبل إيقاف الحساب: alrajhi-update.com/login', 1),
    ];
    // الشريط الحي (2026-12): رسالة موعد بعد نحو ساعة من وقت التشغيل
    final liveMsgs = [...fakeMsgs];
    {
      final now = DateTime.now();
      final t = now.add(const Duration(minutes: 70));
      final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
      for (final c in [
        'نتقابل الساعة $h12',
        'نتقابل الساعة $h12 ${t.hour >= 12 ? 'مساءً' : 'صباحاً'}',
        'نتقابل الساعة ${t.hour}',
      ]) {
        if (LiveBarService.nextAppointment(
                [(id: 'x', text: c, sentAt: now)], now) != null) {
          liveMsgs.add(msg('m10', 'u2', c, 0));
          break;
        }
      }
    }
    // ignore: invalid_use_of_visible_for_testing_member
    ChatScreen.debugMessageStream = (_) =>
        Stream.value(_liveShot ? liveMsgs : fakeMsgs);
    await initFakeSupabaseSession(routes: {
      // رسائل مزيفة حتى ترسم شاشة المحادثة فقاعات حقيقية بدل الهيكل
      'rest/v1/messages': fakeMsgs,
      'rest/v1/blocks': <Object>[],
      'rest/v1/conversation_participants': [
        {'conversation_id': 'c1', 'user_id': 'u1', 'last_read_at': ago(60)},
        {'conversation_id': 'c1', 'user_id': 'u2', 'last_read_at': ago(2)},
      ],
      'rest/v1/message_reactions': <Object>[],
      'rest/v1/profiles': [
        {'id': 'u2', 'display_name': 'سارة', 'username': 'sara', 'avatar_url': null},
      ],
      'rpc/mark_read': true,
      'rpc/my_mute_in_conversation': false,
      'rpc/my_chats': [
        row('p1', 'سارة', 'تمام، نتقابل الساعة خمسة', 3, unread: 3, pinned: true),
        row('p2', 'العائلة', 'أمي: لا تنسوا غداء الجمعة عندنا الأسبوع القادم إن شاء الله', 45, unread: 12, group: true, pinned: true),
        row('p3', 'مساعد المتجر', 'تم استلام طلبك رقم 4821', 120, bot: true, verified: true),
        row('p4', 'أحمد بن عبدالرحمن الشمري', 'وصلك العرض اللي أرسلته؟', 400, unread: 1),
        row('p5', 'فريق العمل', 'See you tomorrow at 5', 1500, group: true, unread: 120, muted: true),
        row('p6', 'نورة', '', 3000),
      ],
    });
  });
  tearDownAll(() {
    File('/tmp/audit_report.txt').writeAsStringSync(report.toString());
  });

  for (final e in screens.entries) {
    for (final light in [false, true]) {
      for (final scale in const [1.0, 1.6]) {
        final tag =
            '${lang != 'ar' ? '${lang}_' : (ltr ? 'ltr_' : '')}${e.key}_${light ? "light" : "dark"}${scale == 1.0 ? "" : "_x16"}';
        testWidgets(tag, (tester) async {
          _liveShot = e.key == 'chat_live';
          ignoreGlassTileAsserts();
          LocaleService.lang.value = lang;
          addTearDown(() => LocaleService.lang.value = 'ar');
          tester.view.physicalSize = const Size(390 * 2, 844 * 2);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          Object? err;
          if (e.key.startsWith('sheet_start')) {
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
                SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.hasStrings') return {'value': true};
              return null;
            });
          }
          try {
            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  textScaler: TextScaler.linear(scale),
                ),
                child: renderHarness(
                  e.value(),
                  light ? WaslTheme.light : WaslTheme.dark,
                  rtl: !ltr,
                  overlayDirection: e.key == 'chats_menu' || e.key == 'chat_consent' || e.key.startsWith('sheet_start'),
                ),
              ),
            );
            for (var i = 0; i < 8; i++) {
              await tester.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 40)));
              await tester.pump(const Duration(milliseconds: 200));
            }
            // تفاعل اختياري قبل اللقطة (2026-12)
            if (e.key.startsWith('chat_magic')) {
              await tester.enterText(
                  find.byType(TextField).last,
                  e.key == 'chat_magic'
                      ? 'Can you send me the file today please'
                      : 'ممكن ترسل لي الملف اليوم، لأني محتاجه قبل الاجتماع بكرة');
              await tester.pump(const Duration(milliseconds: 200));
              await tester.tap(find.byKey(const ValueKey('compose-magic')));
              for (var i = 0; i < 4; i++) {
                await tester.pump(const Duration(milliseconds: 200));
              }
            }
            if (e.key.startsWith('sheet_start')) {
              await tester.tap(find.byTooltip('محادثة جديدة').last);
              for (var i = 0; i < 4; i++) {
                await tester.runAsync(
                    () => Future<void>.delayed(const Duration(milliseconds: 40)));
                await tester.pump(const Duration(milliseconds: 200));
              }
              if (e.key == 'sheet_start_typing') {
                await tester.enterText(find.byKey(const Key('start-field')), '@sa');
                for (var i = 0; i < 4; i++) {
                  await tester.runAsync(
                      () => Future<void>.delayed(const Duration(milliseconds: 120)));
                  await tester.pump(const Duration(milliseconds: 200));
                }
              }
            }
            if (e.key == 'chats_menu') {
              // ignore: invalid_use_of_visible_for_testing_member
              SharedPreferences.setMockInitialValues({'menu_use_archive': 3});
              await tester.longPress(find.text('العائلة').first);
              for (var i = 0; i < 6; i++) {
                await tester.runAsync(
                    () => Future<void>.delayed(const Duration(milliseconds: 40)));
                await tester.pump(const Duration(milliseconds: 200));
              }
            }
            if (e.key == 'chat_consent') {
              // ignore: invalid_use_of_visible_for_testing_member
              SharedPreferences.setMockInitialValues({});
              await tester.tap(find.byTooltip('المزيد').last);
              for (var i = 0; i < 4; i++) {
                await tester.pump(const Duration(milliseconds: 200));
              }
              await tester.scrollUntilVisible(
                  find.byKey(const ValueKey('ai-consent-tile')), 120,
                  scrollable: find.byType(Scrollable).last);
              await tester.tap(find.byKey(const ValueKey('ai-consent-tile')));
              for (var i = 0; i < 6; i++) {
                await tester.runAsync(
                    () => Future<void>.delayed(const Duration(milliseconds: 40)));
                await tester.pump(const Duration(milliseconds: 200));
              }
            }
            if (e.key == 'chat_missed') {
              await tester.tap(find.byKey(const ValueKey('missed-card')));
              for (var i = 0; i < 6; i++) {
                await tester.runAsync(
                    () => Future<void>.delayed(const Duration(milliseconds: 60)));
                await tester.pump(const Duration(milliseconds: 200));
              }
            }
            var x = tester.takeException();
            while (x != null) {
              err ??= x;
              x = tester.takeException();
            }
          } catch (ex) {
            err = ex;
          }
          if (err != null) {
            report.writeln(
              'ERR $tag: ${err.toString().split('\n').take(2).join(' | ')}',
            );
          } else {
            report.writeln('OK  $tag');
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('audit_out/$tag.png'),
            );
          }
        });
      }
    }
  }
}


/// حاضنة بطاقة «ابدأ» العائمة: زر قلم في مكانه الحقيقي يفتح البطاقة
class _StartHarness extends StatelessWidget {
  const _StartHarness();

  @override
  Widget build(BuildContext context) {
    const sara = StartPerson(conversationId: 'a', otherId: 'ua', name: 'سارة القحطاني');
    const khaled = StartPerson(conversationId: 'b', otherId: 'ub', name: 'خالد');
    final key = GlobalKey();
    return Scaffold(
      body: const Center(child: Text('المحادثات')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: Builder(
          builder: (ctx) => WaslFab(
            key: key,
            onPressed: () {
              final box = key.currentContext!.findRenderObject() as RenderBox;
              showStartCard(ctx,
                  fabRect: box.localToGlobal(Offset.zero) & box.size,
                  builder: () => StartSheet(
                        people: const [
                          sara,
                          khaled,
                          StartPerson(conversationId: 'c', otherId: 'uc', name: 'نورة'),
                          StartPerson(conversationId: 'd', otherId: 'ud', name: 'أبو فهد'),
                        ],
                        awaiting: const [
                          StartPerson(conversationId: 'c', otherId: 'uc', name: 'نورة', unread: 2),
                        ],
                        groupHint: const [sara, khaled],
                        onSearch: (q) async => [
                          {'id': 'ua', 'username': 'sara_q', 'display_name': 'سارة القحطاني'},
                          {'id': 'ue', 'username': 'salem', 'display_name': 'سالم'},
                        ],
                        onUser: (_) {},
                        onScan: () {},
                        onPerson: (_) {},
                        onNewChat: ({query, invite}) {},
                        onNewGroup: (_) {},
                      ));
            },
            icon: Icons.edit_outlined,
            tooltip: 'محادثة جديدة',
          ),
        ),
      ),
    );
  }
}
