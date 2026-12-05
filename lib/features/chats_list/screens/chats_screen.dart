import 'dart:ui' show ImageFilter;
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wasl_chat/app/config.dart';
import 'package:wasl_chat/features/profile/services/block_service.dart';
import 'package:wasl_chat/features/chats/services/chat_menu_planner.dart';
import 'package:wasl_chat/features/notifications/services/push_service.dart';
import 'package:wasl_chat/features/home_shell/services/quick_action_service.dart';
import 'package:wasl_chat/features/chats/services/smart_line_service.dart';
import 'package:wasl_chat/features/notifications/services/desktop_notify_service.dart';
import 'package:wasl_chat/features/security/services/e2e_service.dart';
import 'package:wasl_chat/features/chats/services/offline_queue_service.dart';
import 'package:wasl_chat/features/chats_list/services/pulse_service.dart';
import 'package:wasl_chat/shared/services/presence_service.dart';
import 'package:wasl_chat/shared/services/realtime_hub_service.dart';
import 'package:wasl_chat/features/saved/services/saved_service.dart';
import 'package:wasl_chat/features/chats/services/smart_order_service.dart';
import 'package:wasl_chat/features/home_shell/services/start_sheet_planner.dart';
import 'package:wasl_chat/features/chats_list/services/widget_data_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/features/studio/services/app_studio_service.dart';
import 'package:wasl_chat/features/studio/widgets/studio_backdrop.dart';
import 'package:wasl_chat/features/statuses/services/status_service.dart';
import 'package:wasl_chat/features/statuses/services/taif_service.dart';
import 'package:wasl_chat/features/home_shell/services/wide_layout_service.dart';
import 'package:wasl_chat/shared/services/qr_scanner.dart';
import 'package:wasl_chat/features/profile/services/username_service.dart';
import 'package:wasl_chat/shared/widgets/common.dart';
import 'package:wasl_chat/features/groups/widgets/group_avatar.dart';
import 'package:wasl_chat/shared/widgets/motion.dart';
import 'package:wasl_chat/shared/widgets/wasl_banner.dart';
import 'package:wasl_chat/features/profile/widgets/profile_quick_card.dart';
import 'package:wasl_chat/features/chats/services/focus_mode_service.dart';
import 'package:wasl_chat/features/blessings/services/prayer_service.dart';
import 'package:wasl_chat/features/profile/services/visitors_service.dart';
import 'package:wasl_chat/features/blessings/services/hijri_service.dart';
import 'package:wasl_chat/features/blessings/services/hijri_occasions_service.dart';
import 'package:wasl_chat/features/blessings/screens/hijri_occasions_screen.dart';
import 'package:wasl_chat/features/profile/screens/profile_screen.dart';
import 'package:wasl_chat/features/profile/screens/profile_visitors_screen.dart';
import 'package:wasl_chat/features/security/screens/e2e_key_screen.dart';
import 'package:wasl_chat/features/home_shell/widgets/island_bar.dart';
import 'package:wasl_chat/features/home_shell/widgets/pulse_header.dart';
import 'package:wasl_chat/features/home_shell/widgets/start_sheet.dart';
import 'package:wasl_chat/features/ai/screens/ai_screen.dart';
import 'package:wasl_chat/features/chats/screens/chat_screen.dart';
import 'package:wasl_chat/features/groups/screens/create_group_screen.dart';
import 'package:wasl_chat/features/chats/screens/new_chat_screen.dart';
import 'package:wasl_chat/features/settings/screens/settings_screen.dart';
import 'package:wasl_chat/features/statuses/screens/statuses_screen.dart';
import 'package:wasl_chat/features/search/screens/unified_search_screen.dart';
import 'package:wasl_chat/shared/widgets/wasl_popup.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  List<Map<String, dynamic>> _chats = [];
  bool _loading = true;
  StreamSubscription<Map<String, dynamic>>? _hubSub;
  // فك تشفير سطر المعاينة (المحادثات الخاصة): النص المشفّر -> الصريح
  final Map<String, String> _previews = {};

  /// أسماء المجموعات المفكوكة: الاسم المشفر -> الصريح
  final Map<String, String> _titles = {};
  bool _showArchived = false;
  // الحالات/القصص: مجمّعة حسب صاحبها (حالتي أولاً)
  List<Map<String, dynamic>> _statusGroups = [];

  // «رسائلي المحفوظة»: صف مثبّت أعلى القائمة (المرحلة 4)
  String? _savedId;

  @override
  void initState() {
    super.initState();
    // الترتيب الذكي (المرحلة 9 أ): تحميل الحالة والعدّادات المحلية، وإعادة
    // بناء القائمة عند تغيير المفتاح من الإعدادات
    unawaited(SmartOrderService.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    }));
    SmartOrderService.enabled.addListener(_onSmartOrderChanged);
    _load();
    _loadStatuses();
    _loadSaved();
    unawaited(_initPulse());
    // تحديث القائمة فور وصول أي رسالة جديدة + إشعار سطح المكتب
    // (المرحلة 12: بلا FCM على المكتب — الحكم هنا فلا إشعار وهو مفتوح
    // أو المحادثة معروضة أو رسالتك أنت)
    // 1.2.0: الإصغاء عبر مركز Realtime الواحد — بلا قناة لكل زيارة:
    // الزيارة لا تنضم للخادم إطلاقاً، والمالك مفتاح واحد فالتسريب يُرفض
    if (RealtimeHubService.registry.attach('chats-list')) {
      _hubSub = RealtimeHubService.messagesInserted.listen((row) {
        DesktopNotifyService.onMessageInserted(row);
        _load();
      });
    }
  }

  @override
  void dispose() {
    SmartOrderService.enabled.removeListener(_onSmartOrderChanged);
    _disposePulse();
    _hubSub?.cancel();
    _hubSub = null;
    RealtimeHubService.registry.detach('chats-list');
    super.dispose();
  }

  void _onSmartOrderChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      final data = await supabase.rpc('my_chats');
      if (!mounted) return;
      final chats = List<Map<String, dynamic>>.from(data as List);
      setState(() {
        _chats = chats;
        _loading = false;
      });
      // إجمالي غير المقروء (المؤرشفة والمكتومة لا تحسب) لشارة تبويب المحادثات
      UnreadHub.total.value = chats
          .where((c) => c['archived'] != true && c['muted'] != true)
          .fold<int>(0, (s, c) => s + ((c['unread'] as num?)?.toInt() ?? 0));
      _decryptPreviews(chats);
      _decryptTitles(chats);
      _updateWidget(chats);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// فك أسماء المجموعات المشفرة في الخلفية (القديم الصريح يمر كما هو)
  void _decryptTitles(List<Map<String, dynamic>> chats) {
    for (final c in chats) {
      if (c['is_group'] != true) continue;
      final cid = c['conversation_id'] as String;
      final t = (c['title'] ?? '') as String;
      if (_titles.containsKey(t)) continue;
      _titles[t] = E2eService.isEncrypted(t) ? '🔒 مجموعة مشفرة' : t;
      E2eService.groupTitle(cid, t).then((plain) {
        if (mounted) setState(() => _titles[t] = plain);
      });
    }
  }

  /// الاسم المعروض لصف المحادثة (مفكوكاً إن كان مشفراً)
  String _nameOf(Map<String, dynamic> c) {
    final t = (c['title'] ?? '') as String;
    return _titles[t] ?? (E2eService.isEncrypted(t) ? 'مجموعة' : t);
  }

  /// جلب الحالات النشطة وتجميعها (صامت عند الفشل — الشريط اختياري)
  Future<void> _loadStatuses() async {
    try {
      final rows = await StatusService.feed();
      if (!mounted) return;
      setState(() {
        _statusGroups = StatusService.groupByAuthor(
            rows, supabase.auth.currentUser!.id);
      });
    } catch (_) {}
  }

  /// يفك تشفير المعاينات المشفّرة في الخلفية (المحادثات الخاصة والمجموعات الخاصة)
  void _decryptPreviews(List<Map<String, dynamic>> chats) {
    for (final c in chats) {
      final lm = c['last_message'] as String?;
      if (lm == null || !E2eService.isEncrypted(lm) || _previews.containsKey(lm)) {
        continue;
      }
      _previews[lm] = '🔒 رسالة مشفرة';
      final cid = c['conversation_id'] as String;
      final Future<String> job = c['is_group'] == true
          ? E2eService.previewGroup(conversationId: cid, content: lm)
          : E2eService.preview(
              conversationId: cid,
              otherId: c['other_id'] as String?,
              content: lm,
            );
      job.then((plain) {
        if (!mounted) return;
        setState(() => _previews[lm] = plain);
        // معاينة الويدجت تتحدّث بعد فك النص أيضاً (0.21.0)
        _updateWidget(_chats);
      });
    }
  }

  /// 2.5.0: كان يعرض الساعة فقط حتى لرسالة من الشهر الماضي — الآن
  /// اليوم/أمس/اسم اليوم/التاريخ كتطبيقات المراسلة الكبرى (shortTime)
  String _time(String? iso) => shortTime(iso);

  /// ويدجت «آخر المحادثات» (0.21.0): يكتب آخر 3 محادثات ظاهرة (المؤرشفة
  /// خارجها) بالمعاينة المفكوكة إن وصلت — كل شيء محلي على الجهاز حصراً،
  /// والفشل يهبط للسلوك السابق (بلا ويدجت محدث) بلا أي تعطيل.
  void _updateWidget(List<Map<String, dynamic>> chats) {
    final rows = <WidgetRow>[];
    for (final c in chats) {
      if (c['archived'] == true) continue;
      final name = _nameOf(c);
      rows.add(WidgetRow(name, _preview(c), _time(c['last_at'] as String?),
          (c['unread'] as num?)?.toInt() ?? 0));
      if (rows.length >= WidgetDataService.maxRows) break;
    }
    WidgetDataService.update(rows);
  }

  String _preview(Map<String, dynamic> c) {
    switch (c['last_type']) {
      case 'image':
        return '📷 صورة';
      case 'voice':
        return '🎤 رسالة صوتية';
      case 'video':
        return '🎬 فيديو';
      case 'file':
        return '📎 ملف';
      default:
        final raw = (c['last_message'] as String?) ?? 'ابدأ المحادثة';
        if (E2eService.isEncrypted(raw)) {
          return _previews[raw] ?? '🔒 رسالة مشفرة';
        }
        return raw;
    }
  }

  /// جلب صف المحفوظة (يُنشأ عند أول استخدام) وسطر معاينتها المفكوك
  Future<void> _loadSaved() async {
    try {
      final id = await SavedService.id();
      if (!mounted) return;
      setState(() {
        _savedId = id;
      });
    } catch (_) {
      // بلا ترحيل 025: لا صف محفوظة وبقية القائمة تعمل
    }
  }

  /// قائمة المحادثات الظاهرة بالترتيب المعتمد: الترتيب الذكي المحلي
  /// (المرحلة 9 أ) في القائمة الرئيسية عند فعله، وترتيب الخادم الأصلي
  /// في المؤرشفة أو عند التعطيل
  List<Map<String, dynamic>> _orderedVisible() {
    final filtered = _chats
        .where((c) => (c['archived'] == true) == _showArchived)
        .where((c) => _showArchived || _matchesFilter(c))
        .toList();
    if (_showArchived || !SmartOrderService.enabled.value) return filtered;
    return SmartOrderService.order(
      filtered,
      previews: _previews,
      openCounts: SmartOrderService.openCounts,
    );
  }

  bool _isWaiting(Map<String, dynamic> c) {
    if (c['muted'] == true) return false;
    final unread = (c['unread'] as num?)?.toInt() ?? 0;
    return SmartLineService.forPreview(_preview(c), unread: unread)?.kind == SmartLineKind.question;
  }

  bool _matchesFilter(Map<String, dynamic> c) => switch (_filter) {
        ChatFilter.all => true,
        ChatFilter.unread => ((c['unread'] as num?)?.toInt() ?? 0) > 0,
        ChatFilter.waiting => _isWaiting(c),
        ChatFilter.pinned => c['pinned'] == true,
        ChatFilter.groups => c['is_group'] == true,
      };

  void _openSaved() {
    final id = _savedId;
    if (id == null) return;
    unawaited(_openChat(TwoPaneSpec(
      conversationId: id,
      title: SavedService.title,
      isGroup: true,
      encrypted: true,
      isSaved: true,
    )));
  }

  /// فتح صف محادثة من القائمة أو من سطر النبض
  void _openRow(Map<String, dynamic> c) {
    final isGroup = c['is_group'] == true;
    final isBot = !isGroup && c['is_bot'] == true;
    final official = c['official'] == true;
    // عدّاد التفاعل المحلي للترتيب الذكي (9 أ) — بلا أي شبكة
    unawaited(SmartOrderService.recordOpen(c['conversation_id'] as String));
    unawaited(_openChat(TwoPaneSpec(
      conversationId: c['conversation_id'] as String,
      title: _nameOf(c),
      isGroup: isGroup,
      otherId: c['other_id'] as String?,
      isBot: isBot,
      encrypted: official ? false : (isGroup || !isBot),
      officialVerified: c['verified'] == true,
      initialAvatar: isGroup ? null : c['avatar_url'] as String?,
    )));
  }

  // ---------- رأس النبض (2026-12) ----------
  final _scroll = ScrollController();
  bool _collapsed = false;
  bool _online = true;
  StreamSubscription<List<ConnectivityResult>>? _netSub;
  String? _myName;
  String? _myAvatar;
  String _myBio = '';
  bool _myVerified = false;
  ChatFilter _filter = ChatFilter.all;
  bool _bannerOpen = true;
  String? _prayer;
  List<ProfileVisitor> _visitors = const [];
  Timer? _prayerTick;
  (double, double)? _coords;

  void _onScroll() {
    final c = _scroll.hasClients && _scroll.offset > 260;
    if (c != _collapsed) setState(() => _collapsed = c);
  }

  void _onQueue() {
    if (mounted) setState(() {});
  }

  Future<void> _initPulse() async {
    _scroll.addListener(_onScroll);
    OfflineQueueService.count.addListener(_onQueue);
    try {
      final first = await Connectivity().checkConnectivity();
      if (mounted) setState(() => _online = !first.contains(ConnectivityResult.none) || first.length > 1);
      _netSub = Connectivity().onConnectivityChanged.listen((r) {
        final on = !(r.length == 1 && r.first == ConnectivityResult.none);
        if (on != _online && mounted) setState(() => _online = on);
      });
    } catch (_) {}
    FocusModeService.on.addListener(_onQueue);
    unawaited(FocusModeService.load());
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => _bannerOpen = prefs.getBool(_kBannerOpen) ?? true);
    } catch (_) {}
    unawaited(_initPrayer());
    unawaited(VisitorsService.load().then((_) async {
      if (!VisitorsService.on.value) return;
      final v = await VisitorsService.list();
      if (mounted) setState(() => _visitors = v);
    }));
    await _initPulseProfile();
  }

  static const _kBannerOpen = 'wasl.banner.open.v1';

  Future<void> _initPrayer({bool ask = false}) async {
    _coords = await PrayerService.coords(ask: ask);
    _tickPrayer();
    _prayerTick ??= Timer.periodic(const Duration(minutes: 1), (_) => _tickPrayer());
  }

  void _tickPrayer() {
    final c = _coords;
    String? label;
    if (c != null) {
      final now = DateTime.now();
      final n = PrayerService.next(c.$1, c.$2, now);
      if (n != null) label = PrayerService.label(n.$1, n.$2, now);
    }
    if (mounted && label != _prayer) setState(() => _prayer = label);
  }

  void _disposePulse() {
    _prayerTick?.cancel();
    FocusModeService.on.removeListener(_onQueue);
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    OfflineQueueService.count.removeListener(_onQueue);
    _netSub?.cancel();
  }

  Map<String, dynamic>? _chatById(String? id) =>
      id == null ? null : _chats.where((c) => c['conversation_id'] == id).firstOrNull;

  List<PulseEntry> _pulseEntries() => [
        for (final c in _chats)
          if (c['is_bot'] != true && c['official'] != true)
            PulseEntry(
              id: c['conversation_id'] as String,
              name: _nameOf(c),
              preview: _preview(c),
              unread: (c['unread'] as num?)?.toInt() ?? 0,
              muted: c['muted'] == true,
              archived: c['archived'] == true,
            ),
      ];

  /// أقرب الناس للخيوط: محادثات فردية غير مؤرشفة، الجديد أولاً ثم الأكثر فتحاً
  List<BannerPal> _pals() {
    final people = _chats
        .where((c) =>
            c['is_group'] != true && c['is_bot'] != true && c['official'] != true && c['archived'] != true)
        .toList();
    int opens(Map<String, dynamic> c) => SmartOrderService.openCounts[c['conversation_id']] ?? 0;
    int unread(Map<String, dynamic> c) => (c['muted'] == true) ? 0 : ((c['unread'] as num?)?.toInt() ?? 0);
    people.sort((a, b) {
      final u = (unread(b) > 0 ? 1 : 0) - (unread(a) > 0 ? 1 : 0);
      return u != 0 ? u : opens(b) - opens(a);
    });
    return [
      for (final c in people.take(3))
        () {
          // «طيف» لم تره من هذا الشخص؟ الخيط يحمل حلقته والنقر يفتحه
          final gi = _statusGroups.indexWhere(
              (g) => g['is_me'] != true && g['author_id'] == c['other_id'] && g['all_viewed'] != true);
          final now = DateTime.now().toUtc();
          var life = 0.0;
          if (gi >= 0) {
            for (final st in (_statusGroups[gi]['statuses'] as List)) {
              final l = TaifService.life(DateTime.tryParse('${st['created_at']}'),
                  DateTime.tryParse('${st['expires_at']}'), now);
              if (l > life) life = l;
            }
          }
          return BannerPal(
            name: _nameOf(c),
            url: c['avatar_url'] as String?,
            hot: unread(c) > 0,
            taif: gi >= 0,
            taifLife: life,
            onTap: () => gi >= 0 ? _openAuthor(gi) : _openRow(c),
          );
        }(),
    ];
  }

  Widget _pulseHeader() {
    final now = DateTime.now();
    final entries = _pulseEntries();
    final p = PulseService.compute(entries,
        now: now, myName: _myName, online: _online, queued: OfflineQueueService.count.value);
    final g = PulseService.glance(entries, now: now);
    final target = _chatById(p.targetId);
    final archivedCount = _chats.where((c) => c['archived'] == true).length;
    final occ = HijriOccasionsService.upcoming(now: now, withinDays: 14, limit: 1);
    final (_, hm, hd) = HijriService.toHijri(now);
    final glance = <GlanceItem>[
      if (g.waiting > 0)
        GlanceItem(Icons.hourglass_bottom_rounded, WaslColors.warning, '${g.waiting}', 'ينتظر ردّك',
            () => setState(() => _filter = ChatFilter.waiting)),
      if (g.appointment != null)
        GlanceItem(Icons.event_rounded, WaslColors.indigo, g.appointment!, 'موعد قريب', () {
          final c = _chatById(g.appointmentId);
          if (c != null) _openRow(c);
        }),
      if (g.fresh > 0)
        GlanceItem(Icons.mark_chat_unread_rounded, WaslColors.teal, '${g.fresh}', 'محادثات جديدة',
            () => setState(() => _filter = ChatFilter.unread)),
      if (occ.isNotEmpty)
        GlanceItem(Icons.nightlight_round, WaslColors.violet, HijriOccasionsService.daysLabel(occ.first.days),
            occ.first.occasion.title, () => _open(const HijriOccasionsScreen())),
      if (VisitorsService.on.value && _visitors.isNotEmpty)
        GlanceItem(Icons.visibility_rounded, WaslColors.info, _visitors.first.name,
            _visitors.length == 1 ? 'زار ملفك' : 'و${_visitors.length - 1} زاروا ملفك',
            () => _open(const ProfileVisitorsScreen())),
      if (FocusModeService.on.value)
        GlanceItem(Icons.do_not_disturb_on_rounded, WaslColors.orange, FocusModeService.label.value ?? 'تركيز',
            'الإشعارات العامة صامتة', () => unawaited(_showFocusMenu())),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      WaslBanner(
        name: _myName ?? 'أنا',
        avatarUrl: _myAvatar,
        verified: _myVerified,
        bio: _myBio,
        secure: E2eService.isReady,
        online: _online,
        greeting: p.greeting,
        pulse: p,
        onPulseTap: target == null ? null : () => _openRow(target),
        pals: _pals(),
        onMe: _openMe,
        onTaif: () => unawaited(_openMine()),
        myTaif: _statusGroups.any((g) => g['is_me'] == true),
        onProfileMenu: () => unawaited(_showProfileMenu()),
        onSaved: _openSaved,
        onQr: () => unawaited(_startScan()),
        focusLabel: FocusModeService.on.value ? (FocusModeService.label.value ?? 'تركيز') : null,
        onFocus: () => unawaited(_showFocusMenu()),
        hijri: '$hd ${HijriService.hijriMonths[hm - 1]}',
        onHijri: () => _open(const HijriOccasionsScreen()),
        prayer: _prayer ?? (kIsWeb ? null : 'مواقيت الصلاة'),
        onPrayer: () => unawaited(_initPrayer(ask: true)),
        expanded: _bannerOpen,
        onToggle: () {
          setState(() => _bannerOpen = !_bannerOpen);
          unawaited(SharedPreferences.getInstance().then((x) => x.setBool(_kBannerOpen, _bannerOpen)));
        },
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        child: _bannerOpen ? GlanceRow(items: glance) : const SizedBox(width: double.infinity),
      ),
      OmniField(
        onTap: () => _open(const UnifiedSearchScreen()),
        onAi: () => _open(const AiScreen()),
        onMic: IslandShortcuts.voice,
      ),
      FilterChipsRow(
        value: _filter,
        onChanged: (f) => setState(() => _filter = f),
        waiting: g.waiting,
        archived: archivedCount,
        onArchived: () => setState(() => _showArchived = true),
      ),
      const SizedBox(height: WaslSpace.xs),
    ]);
  }

  /// القائمة تحت شريط الحالة، والشريط المصغّر يطفو فوقها بعد التمرير
  Widget _shell(PreferredSizeWidget bar, Widget body) {
    if (_showArchived) return body;
    return SafeArea(
      bottom: false,
      child: Stack(children: [
        body,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !_collapsed,
            child: AnimatedOpacity(
              opacity: _collapsed ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    height: kToolbarHeight,
                    color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: .82),
                    child: bar,
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// حالتك السريعة = وضع تركيز بمدة تنتهي وحدها
  Future<void> _showFocusMenu() async {
    final now = DateTime.now();
    await showWaslPopup<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(
            title: Text('حالتك الآن', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('تُسكت رسائل المجموعات العامة، وتصلك الأسئلة المباشرة وذكر اسمك والتحذيرات'),
          ),
          for (final (name, until) in FocusModeService.presets(now))
            ListTile(
              leading: Icon(
                  FocusModeService.label.value == name ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: WaslColors.warning),
              title: Text(name),
              subtitle: Text(until == null
                  ? 'حتى توقفه'
                  : 'حتى ${until.hour.toString().padLeft(2, '0')}:${until.minute.toString().padLeft(2, '0')}'),
              onTap: () {
                Navigator.pop(ctx);
                unawaited(FocusModeService.set(name, to: until));
              },
            ),
          if (FocusModeService.on.value)
            ListTile(
              leading: const Icon(Icons.notifications_active_outlined, color: WaslColors.teal),
              title: const Text('متاح — أوقف الإسكات'),
              onTap: () {
                Navigator.pop(ctx);
                unawaited(FocusModeService.set(null));
              },
            ),
        ]),
      ),
    );
  }

  /// بطاقة الملف السريعة (زر أعلى البانر)
  Future<void> _showProfileMenu() async {
    await showWaslPopup<void>(
      context: context,
      builder: (ctx) => ProfileQuickCard(
        name: _myName ?? 'أنا',
        avatarUrl: _myAvatar,
        secure: E2eService.isReady,
        focusLabel: FocusModeService.on.value ? (FocusModeService.label.value ?? 'تركيز') : null,
        onEditProfile: () => _open(const ProfileScreen()),
        onStatus: () => unawaited(_showFocusMenu()),
        onMyQr: () => _open(const ProfileScreen(openQr: true)),
        onKey: () => unawaited(checkE2eKeys(context, fromSettings: true)),
        onVisitors: () => _open(const ProfileVisitorsScreen()),
        onSettings: _openMe,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openMe() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
    if (mounted) setState(() {});
    unawaited(_initPulseProfile());
  }

  Future<void> _initPulseProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final p = await supabase
          .from('profiles')
          .select('display_name, username, avatar_url, bio, verified')
          .eq('id', uid)
          .single();
      if (mounted) {
        setState(() {
          _myName = (p['display_name'] ?? p['username']) as String?;
          _myAvatar = p['avatar_url'] as String?;
          _myBio = (p['bio'] ?? '') as String;
          _myVerified = p['verified'] == true;
        });
      }
    } catch (_) {}
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
    _loadSaved();
  }

  /// فتح دردشة (1.21.0): الشاشات الواسعة (≥900dp) تفتحها **بجوار القائمة**
  /// كلوحة ثانية، والضيقة فوقها كما هي — نفس المعاملات بلا تكرار منطق.
  Future<void> _openChat(TwoPaneSpec spec) async {
    if (WideLayoutService.isWide(MediaQuery.of(context).size.width)) {
      WideLayoutService.open(spec);
      return;
    }
    await _open(ChatScreen(
      conversationId: spec.conversationId,
      title: spec.title,
      isGroup: spec.isGroup,
      otherId: spec.otherId,
      isChannel: spec.isChannel,
      canPost: spec.canPost,
      encrypted: spec.encrypted,
      starredOnly: spec.starredOnly,
      isSaved: spec.isSaved,
      isBot: spec.isBot,
      officialVerified: spec.officialVerified,
      initialAvatar: spec.initialAvatar,
    ));
  }

  /// حالتي: فتح العارض إن وُجدت حالات، وإلا ورقة النشر
  Future<void> _openMine() async {
    final me = _statusGroups.indexWhere((g) => g['is_me'] == true);
    if (me >= 0) {
      final changed = await openStatusViewer(context, _statusGroups, me);
      if (changed) _loadStatuses();
    } else {
      await showStatusComposer(context);
      _loadStatuses();
    }
  }

  /// فتح حالات صاحب معين من الشريط
  Future<void> _openAuthor(int groupIndex) async {
    final changed = await openStatusViewer(context, _statusGroups, groupIndex);
    if (changed) _loadStatuses();
  }

  final _fabKey = GlobalKey();

  Rect? _fabRect() {
    final box = _fabKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// بحث فوري داخل بطاقة «ابدأ» (نفس استعلام شاشة المحادثة الجديدة، 5 صفوف)
  Future<List<Map<String, dynamic>>> _startSearch(String q) async {
    final data = await supabase
        .from('profiles')
        .select('id, username, display_name, avatar_url, is_bot')
        .ilike('username', '%$q%')
        .neq('id', supabase.auth.currentUser!.id)
        .limit(5);
    return List<Map<String, dynamic>>.from(data)
        .where((u) => !BlockService.isBlocked(u['id'] as String))
        .toList();
  }

  Future<void> _startWithUser(Map<String, dynamic> user) async {
    final isBot = user['is_bot'] == true;
    try {
      final convId = await supabase.rpc('create_direct_chat', params: {'other_id': user['id']});
      if (!mounted) return;
      await _openChat(TwoPaneSpec(
        conversationId: convId as String,
        title: (user['display_name'] ?? user['username']) as String,
        otherId: user['id'] as String,
        isBot: isBot,
        encrypted: !isBot,
        initialAvatar: user['avatar_url'] as String?,
      ));
    } catch (_) {
      if (mounted) _open(NewChatScreen(initialQuery: user['username'] as String?));
    }
  }

  /// مسح QR من البطاقة: رمز شخص → محادثته، رمز دعوة → الانضمام
  Future<void> _startScan() async {
    final raw = await scanQrCode(
      context,
      title: 'امسح رمز وصل',
      hint: 'رمز شخص أو دعوة مجموعة، أو اختر صورة فيها الرمز',
      myLink: () async {
        try {
          final me = supabase.auth.currentUser?.id;
          if (me == null) return null;
          final r = await supabase.from('profiles').select('username').eq('id', me).maybeSingle();
          final u = r?['username'] as String?;
          return (u == null || u.isEmpty) ? null : UsernameService.profileLink(u);
        } catch (_) {
          return null;
        }
      },
    );
    if (!mounted || raw == null) return;
    final intent = StartSheetPlanner.parsePaste(raw);
    if (intent == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('هذا الرمز ليس من وصل شات')));
      return;
    }
    if (intent.kind == PasteKind.invite) {
      _open(NewChatScreen(initialInvite: intent.value));
      return;
    }
    try {
      final user = await UsernameService.lookup(intent.value);
      if (!mounted) return;
      if (user == null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(content: Text('لا يوجد مستخدم بهذا الرمز')));
        return;
      }
      if (user['id'] == supabase.auth.currentUser?.id) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(content: Text('هذا رمزك أنت')));
        return;
      }
      if (BlockService.isBlocked(user['id'] as String)) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(content: Text('لا يمكن فتح محادثة مع مستخدم محظور')));
        return;
      }
      await _startWithUser(user);
    } catch (_) {
      if (mounted) _open(NewChatScreen(initialQuery: intent.value));
    }
  }

  void _showNewSheet() {
    // بطاقة «ابدأ» العائمة: تتمدّد من زر القلم؛ كل الذكاء محلي من قائمة المحادثات
    final now = DateTime.now();
    final people = StartSheetPlanner.people(
        _chats, SmartOrderService.openCounts, now, _nameOf);
    BlockService.ensureLoaded();
    showStartCard(
      context,
      fabRect: _fabRect(),
      builder: () => StartSheet(
        people: people,
        awaiting: StartSheetPlanner.awaiting(_chats, _nameOf),
        groupHint: StartSheetPlanner.groupHint(people, _chats, now),
        onSearch: _startSearch,
        onUser: (u) => unawaited(_startWithUser(u)),
        onScan: () => unawaited(_startScan()),
        onPerson: (p) {
          unawaited(SmartOrderService.recordOpen(p.conversationId));
          unawaited(_openChat(TwoPaneSpec(
            conversationId: p.conversationId,
            title: p.name,
            otherId: p.otherId,
            encrypted: true,
            initialAvatar: p.avatarUrl,
          )));
        },
        onNewChat: ({query, invite}) =>
            _open(NewChatScreen(initialQuery: query, initialInvite: invite)),
        onNewGroup: (members) => _open(CreateGroupScreen(initialMembers: members)),
      ),
    );
  }

  Future<void> _setPrefs(Map<String, dynamic> c,
      {bool? pinned, int? muteHours, bool? archived}) async {
    try {
      await supabase.rpc('set_chat_prefs', params: {
        'p_conv': c['conversation_id'],
        'p_pinned': pinned,
        'p_mute_hours': muteHours,
        'p_archived': archived,
      });
      await _load();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('pin limit')
          ? 'يمكن تثبيت 5 محادثات فقط'
          : 'تعذّر الحفظ';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  /// قائمة الضغط المطوّل الذكية (2026-12): اقتراح بحسب حال المحادثة مع
  /// سببه، ثم بقية الأوامر بترتيب استخدامك، والكتم صف واحد بخياراته.
  Future<void> _chatMenu(Map<String, dynamic> c) async {
    final pinned = c['pinned'] == true;
    final muted = c['muted'] == true;
    final archived = c['archived'] == true;
    final unread = (c['unread'] as num?)?.toInt() ?? 0;
    final usage = <String, int>{};
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      for (final a in ChatMenuAct.values) {
        usage[a.name] = prefs.getInt('menu_use_${a.name}') ?? 0;
      }
    } catch (_) {}
    if (!mounted) return;
    final suggestion = ChatMenuPlanner.suggest(
      unread: unread,
      isGroup: c['is_group'] == true,
      muted: muted,
      pinned: pinned,
      archived: archived,
      lastAt: DateTime.tryParse(c['last_at'] as String? ?? ''),
      now: DateTime.now(),
    );
    void used(ChatMenuAct a) {
      final p = prefs;
      if (p == null) return;
      unawaited(p.setInt('menu_use_${a.name}', (usage[a.name] ?? 0) + 1));
    }

    final convId = c['conversation_id'] as String;
    Widget tileFor(BuildContext ctx, ChatMenuAct a, {String? reason}) {
      final suggested = reason != null;
      final sub = suggested
          ? Text(reason, style: TextStyle(color: context.textSecondary, fontSize: 12.5))
          : null;
      final badge = suggested
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                  color: WaslColors.teal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(WaslRadius.pill)),
              child: Text('مقترح',
                  style: TextStyle(
                      color: context.accentText, fontSize: 11.5, fontWeight: FontWeight.w700)),
            )
          : null;
      void done(VoidCallback f) {
        Navigator.pop(ctx);
        used(a);
        f();
      }

      switch (a) {
        case ChatMenuAct.markRead:
          return ListTile(
            key: ValueKey('chat-menu-${a.name}'),
            leading: const Icon(Icons.done_all_rounded, color: WaslColors.teal),
            title: const Text('تمييز كمقروءة'),
            subtitle: sub,
            trailing: badge,
            onTap: () => done(() async {
              await QuickActionService.markRead(convId);
              unawaited(PushService.clearConversation(convId));
              await _load();
            }),
          );
        case ChatMenuAct.pin:
          return ListTile(
            key: ValueKey('chat-menu-${a.name}'),
            leading: Icon(pinned ? Icons.push_pin_outlined : Icons.push_pin, color: WaslColors.teal),
            title: Text(pinned ? 'إلغاء التثبيت' : 'تثبيت في الأعلى'),
            subtitle: sub,
            trailing: badge,
            onTap: () => done(() => _setPrefs(c, pinned: !pinned)),
          );
        case ChatMenuAct.mute:
          if (muted) {
            return ListTile(
              key: ValueKey('chat-menu-${a.name}'),
              leading: const Icon(Icons.notifications_active_outlined, color: WaslColors.indigo),
              title: const Text('إلغاء الكتم'),
              onTap: () => done(() => _setPrefs(c, muteHours: 0)),
            );
          }
          return ListTile(
            key: ValueKey('chat-menu-${a.name}'),
            leading: const Icon(Icons.notifications_off_outlined, color: WaslColors.indigo),
            title: Row(children: [
              const Text('كتم'),
              if (badge != null) ...[const SizedBox(width: 8), badge],
            ]),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ?sub,
                Wrap(spacing: 8, children: [
                  for (final o in const [(8, '8 ساعات'), (168, 'أسبوع'), (-1, 'دائماً')])
                    ActionChip(
                      key: ValueKey('chat-menu-mute-${o.$1}'),
                      label: Text(o.$2),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => done(() => _setPrefs(c, muteHours: o.$1)),
                    ),
                ]),
              ]),
            ),
          );
        case ChatMenuAct.archive:
          return ListTile(
            key: ValueKey('chat-menu-${a.name}'),
            leading: Icon(archived ? Icons.unarchive_outlined : Icons.archive_outlined,
                color: WaslColors.violet),
            title: Text(archived ? 'إخراج من الأرشيف' : 'أرشفة'),
            subtitle: sub,
            trailing: badge,
            onTap: () => done(() => _setPrefs(c, archived: !archived)),
          );
      }
    }

    final rest = ChatMenuPlanner.order([
      if (unread > 0) ChatMenuAct.markRead,
      ChatMenuAct.pin,
      ChatMenuAct.mute,
      ChatMenuAct.archive,
    ], usage)
        .where((a) => a != suggestion?.act)
        .toList();
    showWaslPopup(
      context: context,
      backgroundColor: context.surfaceAlt,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(WaslRadius.xl))),
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(
            title: Text(_nameOf(c), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          if (suggestion != null) tileFor(ctx, suggestion.act, reason: suggestion.reason),
          if (suggestion != null) const Divider(height: 1, indent: 16, endIndent: 16),
          for (final a in rest) tileFor(ctx, a),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final archivedCount = _chats.where((c) => c['archived'] == true).length;
    final visible = _orderedVisible();
    final bar = AppBar(
        leading: _showArchived
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'رجوع إلى المحادثات',
                onPressed: () => setState(() => _showArchived = false))
            : null,
        title: _showArchived
            ? const Text('المؤرشفة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.1))
            : AnimatedOpacity(
                opacity: _collapsed ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: const Text('المحادثات',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.1)),
              ),
        actions: [
          if (!_showArchived)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _collapsed
                  ? IconButton(
                      key: const ValueKey('bar-search'),
                      tooltip: 'ابحث أو اسأل وصل',
                      onPressed: () => _open(const UnifiedSearchScreen()),
                      icon: const Icon(Icons.search_rounded),
                    )
                  : const SizedBox.shrink(),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: WaslSpace.md),
            child: SecuritySeal(
              secure: E2eService.isReady,
              onTap: _openMe,
              child: UserAvatar(name: _myName ?? 'أنا', url: _myAvatar, radius: 16),
            ),
          ),
        ],
      );
    return PopScope(
      canPop: !_showArchived,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _showArchived = false);
      },
      child: Scaffold(
      appBar: _showArchived ? bar : null,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: WaslFab(
            key: _fabKey,
            onPressed: _showNewSheet,
            onLongPress: IslandShortcuts.voice,
            icon: Icons.edit_outlined,
            tooltip: 'محادثة جديدة · اضغط مطوّلاً للأوامر الصوتية'),
      ),
      body: _shell(bar, _loading
          // ج4: هيكل بشكل الشاشة — شريط الحالات + صفوف المحادثات
          ? const WaslSkeletonList(header: WaslSkeletonStatusStrip())
          : RefreshIndicator(
              onRefresh: () async {
                await Future.wait([_load(), _loadStatuses(), _loadSaved()]);
              },
              child: visible.isEmpty && archivedCount == 0 && _savedId == null
                  ? ListView(controller: _scroll, children: [
                      _pulseHeader(),
                      SizedBox(height: 40),
                      GlassEmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'لا توجد محادثات بعد',
                        subtitle: 'اضغط زر القلم لبدء محادثتك الأولى،\nوكل رسائلك مشفّرة طرف-لطرف',
                        actionLabel: 'ابدأ محادثة',
                        onAction: _showNewSheet,
                      ),
                    ])
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.only(bottom: 120),
                      itemCount: (_showArchived ? 0 : 1) +
                          visible.length +
                          (!_showArchived && _statusGroups.isNotEmpty ? 1 : 0),
                      itemBuilder: (context, index) {
                        // رأس النبض أولاً (2026-12)
                        if (!_showArchived && index == 0) return _pulseHeader();
                        final i = _showArchived ? index : index - 1;
                        // حركة دخول متدرجة للعناصر الأولى (المرحلة 5)
                        var item = _chatListItem(i, visible, archivedCount);
                        // استوديو التطبيق: قائمة على هيئة بطاقات
                        final studio = AppStudioService.style.value;
                        final isStrip = i == 0 && !_showArchived && _statusGroups.isNotEmpty;
                        if (studio.listStyle == StudioListStyle.cards && !isStrip) {
                          item = Container(
                            margin: const EdgeInsets.symmetric(horizontal: WaslSpace.md, vertical: WaslSpace.xs),
                            clipBehavior: Clip.antiAlias,
                            decoration: studioSurfaceDecoration(studio,
                                dark: Theme.of(context).brightness == Brightness.dark,
                                radius: studio.r(18)),
                            child: Material(type: MaterialType.transparency, child: item),
                          );
                        }
                        return i <= 8 ? MotionStagger(index: i, child: item) : item;
                      },
                    ),
            ),)
    ),
    );
  }

  /// عنصر قائمة المحادثات رقم i (شريط الحالات أو المحفوظة أو المؤرشفة أو محادثة)
  Widget _chatListItem(int i, List<Map<String, dynamic>> visible, int archivedCount) {
    if (!_showArchived && _statusGroups.isNotEmpty) {
      if (i == 0) {
        return StatusStrip(
          groups: _statusGroups,
          onTapMe: _openMine,
          onTapAuthor: _openAuthor,
        );
      }
      i -= 1;
    }
    // المحفوظة صارت زراً في البانر والمؤرشفة شريحة في الفلاتر (2026-12)
    final c = visible[i];
                        final pinned = c['pinned'] == true;
                        final muted = c['muted'] == true;
                        final name = _nameOf(c);
                        final isGroup = c['is_group'] == true;
                        final isBot = !isGroup && c['is_bot'] == true;
                        final verified = c['verified'] == true;
                        // الحساب/المجموعة الرسمية: محادثة مفتوحة غير مشفّرة طرفياً (كالبوت)
                        final official = c['official'] == true;
                        final unread = (c['unread'] as num?)?.toInt() ?? 0;
                        final otherId = c['other_id'] as String?;
                        final groupAvatar = c['avatar_url'] as String?;
                        final preview = _preview(c);
                        final when = _time(c['last_at'] as String?);
                        return Semantics(
                          // صف واحد مقروء للقارئ الصوتي: الاسم، غير المقروء، الوقت، المعاينة
                          label: [
                            name,
                            if (unread > 0) '$unread رسائل غير مقروءة',
                            if (pinned) 'مثبّتة',
                            if (muted) 'مكتومة',
                            when,
                            preview,
                          ].where((e) => e.isNotEmpty).join('، '),
                          button: true,
                          excludeSemantics: true,
                          child: ListTile(
                          contentPadding: const EdgeInsetsDirectional.symmetric(
                              horizontal: WaslSpace.lg, vertical: WaslSpace.xxs),
                          leading: Stack(clipBehavior: Clip.none, children: [
                            // 1.13.1: الصورة تطير إلى شريط المحادثة (Hero)
                            Hero(
                              tag: 'chat-avatar-${c['conversation_id']}',
                              child: (isGroup && (groupAvatar ?? '').isNotEmpty)
                                  ? GroupAvatar(
                                      conversationId: c['conversation_id'] as String,
                                      path: groupAvatar,
                                      name: name,
                                    )
                                  : UserAvatar(
                                      name: name,
                                      url: isGroup ? null : c['avatar_url'] as String?,
                                      color: isGroup ? WaslColors.teal : WaslColors.indigo,
                                      icon: isGroup ? Icons.groups_2 : null,
                                    ),
                            ),
                            if (!isGroup)
                              ValueListenableBuilder<Set<String>>(
                                valueListenable: PresenceService.online,
                                builder: (context, online, _) => online.contains(otherId)
                                    ? PositionedDirectional(
                                        bottom: 1,
                                        end: 1,
                                        child: Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: WaslColors.online,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Theme.of(context).scaffoldBackgroundColor,
                                                width: 2.5),
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                          ]),
                          title: Row(children: [
                            Flexible(
                              child: Text(name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: WaslFont.title,
                                      fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w700)),
                            ),
                            if (official) ...[
                              const SizedBox(width: WaslSpace.xs),
                              const OfficialBadge(size: 16),
                            ] else if (verified) ...[
                              const SizedBox(width: WaslSpace.xs),
                              const VerifiedBadge(size: 15),
                            ],
                            if (isBot) ...[
                              const SizedBox(width: WaslSpace.xs),
                              Icon(Icons.smart_toy_outlined,
                                  size: 15, color: WaslColors.violet),
                            ],
                            if (muted) ...[
                              const SizedBox(width: WaslSpace.xs),
                              Icon(Icons.notifications_off_outlined,
                                  size: 15, color: context.textFaint),
                            ],
                          ]),
                          onLongPress: () => _chatMenu(c),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: WaslSpace.xxs),
                            child: Builder(builder: (context) {
                              // السطر الذكي (2026-12): وسم قصير محلي قبل المعاينة
                              final tag = isBot || official
                                  ? null
                                  : SmartLineService.forPreview(preview, unread: unread);
                              final text = Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis);
                              if (tag == null) return text;
                              final color = switch (tag.kind) {
                                SmartLineKind.guard => WaslColors.danger,
                                SmartLineKind.appointment => WaslColors.teal,
                                SmartLineKind.question => WaslColors.indigo,
                              };
                              final icon = switch (tag.kind) {
                                SmartLineKind.guard => Icons.shield_rounded,
                                SmartLineKind.appointment => Icons.event_rounded,
                                SmartLineKind.question => Icons.help_outline_rounded,
                              };
                              return Row(children: [
                                Container(
                                  key: ValueKey('smart-line-${tag.kind.name}'),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(WaslRadius.sm),
                                  ),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(icon, size: 13, color: color),
                                    const SizedBox(width: 3),
                                    Text(tag.label,
                                        style: TextStyle(
                                            color: color,
                                            fontSize: WaslFont.caption,
                                            fontWeight: FontWeight.w800)),
                                  ]),
                                ),
                                const SizedBox(width: WaslSpace.xs),
                                Expanded(child: text),
                              ]);
                            }),
                          ),
                          subtitleTextStyle: unread > 0
                              ? Theme.of(context).textTheme.bodyMedium!.copyWith(
                                  fontSize: WaslFont.body,
                                  color: context.textPrimary,
                                  fontWeight: FontWeight.w600)
                              : null,
                          trailing: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 96),
                            child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(when,
                                  style: TextStyle(
                                      color: unread > 0 && !muted
                                          ? context.accentText
                                          : context.textFaint,
                                      fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w500,
                                      fontSize: WaslFont.small)),
                              const SizedBox(height: WaslSpace.sm),
                              // ارتفاع ثابت للسطر الثاني حتى لا تقفز الصفوف
                              SizedBox(
                                height: 20,
                                child: unread > 0
                                    ? UnreadBadge(unread, muted: muted)
                                    : pinned
                                        ? Icon(Icons.push_pin_rounded,
                                            size: 16, color: context.textFaint)
                                        : null,
                              ),
                            ],
                          )),
                          onTap: () => _openRow(c),
                        ),
                        );
  }
}
