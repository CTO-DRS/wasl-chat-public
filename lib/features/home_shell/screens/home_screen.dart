import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';

import 'package:wasl_chat/features/security/services/shield_service.dart';
import 'package:wasl_chat/features/calls/services/call_service.dart';
import 'package:wasl_chat/features/security/services/device_security_service.dart';
import 'package:wasl_chat/shared/services/l10n.dart';
import 'package:wasl_chat/shared/services/locale_service.dart';
import 'package:wasl_chat/shared/services/presence_service.dart';
import 'package:wasl_chat/features/notifications/services/push_service.dart';
import 'package:wasl_chat/shared/services/realtime_hub_service.dart';
import 'package:wasl_chat/features/studio/services/update_service.dart';
import 'package:wasl_chat/features/voice_rooms/services/voice_commands_service.dart';
import 'package:wasl_chat/features/voice_rooms/services/voice_room_service.dart';
import 'package:wasl_chat/features/studio/services/app_studio_service.dart';
import 'package:wasl_chat/features/home_shell/services/wide_layout_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/common.dart';
import 'package:wasl_chat/features/home_shell/widgets/island_bar.dart';
import 'package:wasl_chat/features/home_shell/widgets/two_pane_shell.dart';
import 'package:wasl_chat/features/ai/screens/ai_screen.dart';
import 'package:wasl_chat/features/calls/screens/call_screen.dart';
import 'package:wasl_chat/features/chats/screens/chat_screen.dart';
import 'package:wasl_chat/features/voice_rooms/screens/voice_room_screen.dart';
import 'package:wasl_chat/features/calls/screens/calls_history_screen.dart';
import 'package:wasl_chat/features/channels/screens/channels_screen.dart';
import 'package:wasl_chat/features/chats_list/screens/chats_screen.dart';
import 'package:wasl_chat/features/communities/screens/communities_screen.dart';
import 'package:wasl_chat/features/security/screens/e2e_key_screen.dart';
import 'package:wasl_chat/features/statuses/screens/statuses_screen.dart' show showStatusComposer;
import 'package:wasl_chat/features/chats/screens/new_chat_screen.dart';
import 'package:wasl_chat/features/groups/screens/create_group_screen.dart';
import 'package:wasl_chat/features/search/screens/unified_search_screen.dart';
import 'package:wasl_chat/features/settings/screens/settings_screen.dart';
import 'package:wasl_chat/shared/widgets/wasl_popup.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _registerShortcuts();
    PresenceService.start();
    PushService.register();
    // Wasl Shield (1.10.0): الإعدادات + اكتشاف الالتقاط حيث يدعم النظام
    unawaited(ShieldService.init());
    // مركز Realtime الواحد (1.2.0): قناة postgres واحدة لكل المشاهدين
    // طويلة العمر بدل قنوات لكل شاشة — أقل انضمامات للخادم وبطارية أقل
    unawaited(RealtimeHubService.start());
    // المرحلة 10: إزالة جهاز كاملة — إصغاء لحظي لإزالة الأجهزة فتسقط الجلسات
    // الميتة محلياً فوراً + مطابقة دورية شبكة أمان
    DeviceSecurityService.attach();
    // المكالمات (0.17.0): الاستماع للواردات وفتح شاشة المكالمة فوراً
    CallService.onIncoming = _openIncomingCall;
    CallService.watchIncoming();
    // المكالمة الجماعية (0.27.0): إصغاء الدعوات اللحظية وعرض ورقة انضمام
    VoiceRoomService.watchInvites();
    VoiceRoomService.incomingInvite.addListener(_showGroupCallInvite);
    // فحص مفتاح التشفير: توليد أول مرة، أو استعادة من النسخة الاحتياطية على جهاز جديد
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkE2eKeys(context);
      _checkUpdates();
      _resumeInitialCall(); // المرحلة 11 أ: فتح بنقرة رن مكالمة فوق القفل
    });
  }

  /// المرحلة 11 أ: فتح التطبيق بنقرة إشعار الرن — إن كانت المكالمة ما تزال
  /// تُرن نعرض شاشتها، وإلا لا شيء صادق (لا شاشة شبح)
  Future<void> _resumeInitialCall() async {
    final data = await PushService.initialCallData();
    if (data == null || !mounted) return;
    final s = await CallService.resumeFromCallData(data);
    if (s != null && mounted) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => CallScreen(session: s)));
    }
  }

  /// مكالمة واردة — شاشة ملء فوق كل شيء
  void _openIncomingCall(CallSession session) {
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen(session: session)));
  }

  /// دعوة مكالمة جماعية وصلت (0.27.0): ورقة انضمام صادقة — والانضمام
  /// يمر بالبوابة نفسها (عضوية RLS وسعة 8) فلا حلول وهمية
  bool _inviteSheetOpen = false;

  Future<void> _showGroupCallInvite() async {
    final inv = VoiceRoomService.incomingInvite.value;
    if (inv == null || _inviteSheetOpen || !mounted) return;
    _inviteSheetOpen = true;
    VoiceRoomService.incomingInvite.value = null;
    try {
      final join = await showWaslPopup<bool>(
        context: context,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(WaslRadius.xl))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(WaslSpace.xl),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                const Icon(Icons.groups_rounded, color: WaslColors.teal),
                const SizedBox(width: WaslSpace.md),
                Expanded(
                  child: Text(inv.bannerText(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: WaslFont.bodyLarge)),
                ),
              ]),
              const SizedBox(height: WaslSpace.sm),
              Text('صوت مباشر بين الأجهزة بلا خادم يسمع — الدعوة لحظية لا تُخزَّن',
                  style: TextStyle(
                      fontSize: WaslFont.meta, color: context.textSecondary)),
              const SizedBox(height: WaslSpace.lg),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('تجاهل'),
                  ),
                ),
                const SizedBox(width: WaslSpace.md),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: WaslColors.teal),
                    onPressed: () => Navigator.pop(ctx, true),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('انضمام'),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      );
      if (join == true && mounted) {
        await showVoiceRoomIntro(
          context,
          conversationId: inv.conversationId,
          title: 'مكالمة جماعية',
          asCall: true,
        );
      }
    } finally {
      _inviteSheetOpen = false;
    }
  }

  /// فحص «تحديث متوفر» بعد فتح التطبيق بثوانٍ (حتى لا يزاحم حوار المفاتيح)
  Future<void> _checkUpdates() async {
    await Future.delayed(const Duration(seconds: 4));
    final update = await UpdateService.check();
    if (update == null || !mounted) return;
    final notes = (update['notes'] as String?) ?? '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحديث متوفر'),
        content: Text(
            'الإصدار ${update['version'] ?? ''} متاح الآن.${notes.isEmpty ? '' : '\n\n$notes'}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لاحقاً')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              UpdateService.openDownload();
            },
            child: const Text('تحميل الآن'),
          ),
        ],
      ),
    );
  }

  /// الأوامر الصوتية متاحة على الويب والجوال — سطح المكتب لا (خدمة النظام غير موجودة)
  static bool get _voiceSupported => kIsWeb || Platform.isAndroid || Platform.isIOS;

  void _handleVoiceCommand(VoiceCommand cmd) {
    final action = cmd.action;
    if (action.startsWith('tab:')) {
      final i = int.tryParse(action.substring(4));
      if (i == 4 && mounted) {
        // الإعدادات خرجت من الشريط إلى صورتك أعلى المحادثات (2026-12)
        Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
        return;
      }
      if (i != null && i >= 0 && i < _pages.length && mounted) {
        setState(() => _index = i);
      }
      return;
    }
    if (action == 'ai') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen()));
      return;
    }
    if (action == 'newchat') {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const NewChatScreen()));
    }
  }

  /// ورقة الأوامر الصوتية (المرحلة 5)
  void _openVoiceCommands() {
    HapticFeedback.selectionClick();
    showWaslPopup<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(ctx).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(WaslRadius.xl)),
        ),
        child: VoiceCommandsSheet(onCommand: _handleVoiceCommand),
      ),
    );
  }

  @override
  void dispose() {
    DeviceSecurityService.detach();
    PresenceService.stop();
    CallService.onIncoming = null;
    CallService.stopWatching();
    VoiceRoomService.incomingInvite.removeListener(_showGroupCallInvite);
    VoiceRoomService.stopWatchingInvites();
    unawaited(RealtimeHubService.stop()); // فك القناة الواحدة عند الخروج
    super.dispose();
  }

  static const _pages = <Widget>[
    ChatsScreen(),
    CommunitiesScreen(),
    ChannelsScreen(),
    CallsHistoryScreen(),
  ];

  // الجزيرة (2026-12): تصغر مع التمرير لأسفل وتعود مع الصعود
  bool _compact = false;

  bool _onScrollNote(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final c = n.direction == ScrollDirection.reverse
        ? true
        : n.direction == ScrollDirection.forward
            ? false
            : _compact;
    if (c != _compact) setState(() => _compact = c);
    return false;
  }

  void _registerShortcuts() {
    IslandShortcuts.voice = _voiceSupported ? _openVoiceCommands : null;
    IslandShortcuts.register(0, [
      IslandShortcut('محادثة جديدة', Icons.edit_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewChatScreen()))),
      IslandShortcut('طيف جديد', Icons.auto_awesome_outlined, () => showStatusComposer(context)),
      IslandShortcut('مجموعة جديدة', Icons.group_add_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateGroupScreen()))),
      IslandShortcut('ابحث أو اسأل وصل', Icons.search_rounded,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UnifiedSearchScreen()))),
      if (_voiceSupported) IslandShortcut('الأوامر الصوتية', Icons.mic_rounded, _openVoiceCommands),
      IslandShortcut('الإعدادات', Icons.settings_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
    ]);
    IslandShortcuts.register(3, [
      IslandShortcut('اتصال جديد', Icons.add_call,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewChatScreen()))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: ValueListenableBuilder<TwoPaneSpec?>(
        valueListenable: WideLayoutService.activeChat,
        builder: (context, spec, _) => LayoutBuilder(
          builder: (context, constraints) {
            // التخطيط الواسع (1.21.0): قائمة + دردشة جنب إلى جنب في تبويب
            // المحادثات من عتبة 900dp — والبقية عمود واحد كما هي
            if (TwoPaneRules.showSplit(
                width: constraints.maxWidth,
                chatsTabActive: _index == 0,
                hasOpenChat: spec != null)) {
              final s = spec!;
              return TwoPaneShell(
                list: _pages[0],
                detail: ChatScreen(
                  conversationId: s.conversationId,
                  title: s.title,
                  isGroup: s.isGroup,
                  otherId: s.otherId,
                  isChannel: s.isChannel,
                  canPost: s.canPost,
                  encrypted: s.encrypted,
                  starredOnly: s.starredOnly,
                  isSaved: s.isSaved,
                  isBot: s.isBot,
                  officialVerified: s.officialVerified,
                  initialAvatar: s.initialAvatar,
                ),
                onClosed: WideLayoutService.clear,
              );
            }
            // الأوامر الصوتية صارت ضغطة مطوّلة على زر «ابدأ» واختصاراً في الجزيرة
            return NotificationListener<UserScrollNotification>(
              onNotification: _onScrollNote,
              child: IndexedStack(index: _index, children: _pages),
            );
          },
        ),
      ),
      // الشريط السفلي حسب «استوديو التطبيق»: عائم (الأصل) أو كلاسيكي أو بسيط
      bottomNavigationBar: ValueListenableBuilder<StudioStyle>(
        valueListenable: AppStudioService.style,
        builder: (context, studio, _) {
          final bar = NavigationBar(
                  height: studio.navLabels ? 68 : 60,
                  backgroundColor: Colors.transparent,
                  indicatorColor: studio.accentColor.withValues(alpha: 0x55 / 255),
                  labelBehavior: studio.navLabels
                      ? NavigationDestinationLabelBehavior.alwaysShow
                      : NavigationDestinationLabelBehavior.alwaysHide,
                  selectedIndex: _index,
                  onDestinationSelected: (i) {
                    AppStudioService.tick();
                    setState(() => _index = i);
                  },
                  destinations: [
                    NavigationDestination(
                        icon: _NavBadge(icon: Icons.chat_bubble_outline),
                        selectedIcon: _NavBadge(icon: Icons.chat_bubble, selected: true),
                        label: l10nT('nav_chats', LocaleService.lang.value)),
                    NavigationDestination(
                        icon: const Icon(Icons.groups_2_outlined),
                        selectedIcon: const Icon(Icons.groups_2),
                        label: l10nT('nav_communities', LocaleService.lang.value)),
                    NavigationDestination(
                        icon: const Icon(Icons.campaign_outlined),
                        selectedIcon: const Icon(Icons.campaign),
                        label: l10nT('nav_channels', LocaleService.lang.value)),
                    NavigationDestination(
                        icon: const Icon(Icons.call_outlined),
                        selectedIcon: const Icon(Icons.call),
                        label: l10nT('nav_calls', LocaleService.lang.value)),
                  ],
                );
          switch (studio.nav) {
            case StudioNav.floating:
              return IslandBar(
                index: _index,
                compact: _compact,
                accent: studio.accentColor,
                radius: studio.r(30),
                onSelect: (i) {
                  AppStudioService.tick();
                  setState(() {
                    _index = i;
                    _compact = false;
                  });
                },
                tabs: [
                  IslandTab(
                      icon: Icons.chat_bubble_outline,
                      selectedIcon: Icons.chat_bubble,
                      label: l10nT('nav_chats', LocaleService.lang.value),
                      badge: UnreadHub.total),
                  IslandTab(
                      icon: Icons.groups_2_outlined,
                      selectedIcon: Icons.groups_2,
                      label: l10nT('nav_communities', LocaleService.lang.value)),
                  IslandTab(
                      icon: Icons.campaign_outlined,
                      selectedIcon: Icons.campaign,
                      label: l10nT('nav_channels', LocaleService.lang.value)),
                  IslandTab(
                      icon: Icons.call_outlined,
                      selectedIcon: Icons.call,
                      label: l10nT('nav_calls', LocaleService.lang.value)),
                ],
              );
            case StudioNav.classic:
              return Container(
                decoration: BoxDecoration(
                  color: context.surfaceAlt,
                  border: Border(top: BorderSide(color: context.hairline)),
                ),
                child: SafeArea(top: false, child: bar),
              );
            case StudioNav.minimal:
              return ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: SafeArea(top: false, child: bar),
                ),
              );
          }
        },
      ),
    );
  }
}

/// شارة عدد غير المقروء فوق أيقونة تبويب «المحادثات» في الشريط السفلي
/// — تقرأ من UnreadHub وتختفي تلقائياً عند تصفير كل المحادثات.
class _NavBadge extends StatelessWidget {
  const _NavBadge({required this.icon, this.selected = false});
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final base = Icon(icon, size: 24);
    return ValueListenableBuilder<int>(
      valueListenable: UnreadHub.total,
      builder: (context, total, _) {
        if (total <= 0) return base;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            base,
            PositionedDirectional(
              top: -6,
              end: -10,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor == Colors.transparent
                      ? context.surfaceAlt
                      : Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(WaslRadius.pill),
                ),
                // 2.5.0: الشارة الموحّدة (تدرج الهوية، دائرة للرقم الواحد) بدل
                // التركواز بنص أبيض (2.49:1 — تحت عتبة القراءة)
                child: UnreadBadge(total),
              ),
            ),
          ],
        );
      },
    );
  }
}

