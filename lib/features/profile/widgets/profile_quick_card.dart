import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/profile/services/privacy_service.dart';
import 'package:wasl_chat/features/profile/services/visitors_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/common.dart';

/// بطاقة الملف السريعة (2026-12) — من زر الملف أعلى البانر: حالتك، زوّارك،
/// رمزك، وضع التخفي ومفاتيح الخصوصية الحية، المظهر، ومفتاح التشفير.
class ProfileQuickCard extends StatefulWidget {
  const ProfileQuickCard({
    super.key,
    required this.name,
    required this.avatarUrl,
    required this.secure,
    required this.focusLabel,
    required this.onEditProfile,
    required this.onStatus,
    required this.onMyQr,
    required this.onKey,
    required this.onVisitors,
    required this.onSettings,
  });

  final String name;
  final String? avatarUrl;
  final bool secure;
  final String? focusLabel;
  final VoidCallback onEditProfile;
  final VoidCallback onStatus;
  final VoidCallback onMyQr;
  final VoidCallback onKey;
  final VoidCallback onVisitors;
  final VoidCallback onSettings;

  @override
  State<ProfileQuickCard> createState() => _ProfileQuickCardState();
}

class _ProfileQuickCardState extends State<ProfileQuickCard> {
  bool get _ghost =>
      !PrivacyService.shareReads.value && !PrivacyService.sharePresence.value && !PrivacyService.shareTyping.value;

  Future<void> _setPriv(String key, ValueNotifier<bool> n, bool v) async {
    await PrivacyService.set(key, v);
    if (mounted) setState(() => n.value = v);
  }

  Future<void> _ghostMode(bool on) async {
    await _setPriv('wasl_priv_reads', PrivacyService.shareReads, !on);
    await _setPriv('wasl_priv_presence', PrivacyService.sharePresence, !on);
    await _setPriv('wasl_priv_typing', PrivacyService.shareTyping, !on);
  }

  void _go(VoidCallback f) {
    Navigator.pop(context);
    f();
  }

  @override
  Widget build(BuildContext context) {
    final dark = ThemeService.mode.value != ThemeMode.light;
    Widget tile(IconData ic, Color c, String t, {String? sub, Widget? trailing, VoidCallback? onTap, Key? key}) =>
        ListTile(
          key: key,
          dense: true,
          leading: Icon(ic, color: c),
          title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: sub == null ? null : Text(sub, style: const TextStyle(fontSize: WaslFont.small)),
          trailing: trailing ?? Icon(Icons.chevron_left_rounded, color: context.textTertiary),
          onTap: onTap,
        );
    Widget sw(IconData ic, Color c, String t, bool v, ValueChanged<bool> on, {String? sub, Key? key}) =>
        SwitchListTile(
          key: key,
          dense: true,
          secondary: Icon(ic, color: c),
          title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: sub == null ? null : Text(sub, style: const TextStyle(fontSize: WaslFont.small)),
          value: v,
          activeThumbColor: WaslColors.teal,
          onChanged: on,
        );
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            key: const ValueKey('quick-me'),
            leading: UserAvatar(name: widget.name, url: widget.avatarUrl, radius: 22),
            title: Text(widget.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: WaslFont.title)),
            subtitle: Text(widget.secure ? 'التشفير طرف-لطرف مفعّل' : 'مفتاح التشفير يحتاجك',
                style: TextStyle(color: widget.secure ? WaslColors.teal : WaslColors.warning, fontWeight: FontWeight.w700)),
            trailing: TextButton(onPressed: () => _go(widget.onEditProfile), child: const Text('تعديل')),
          ),
          const Divider(height: 1),
          tile(Icons.do_not_disturb_on_outlined, WaslColors.warning, 'حالتك',
              sub: widget.focusLabel == null ? 'متاح · اختر مشغول أو في اجتماع أو نائم' : '${widget.focusLabel} · الإشعارات العامة صامتة',
              onTap: () => _go(widget.onStatus)),
          ValueListenableBuilder<int>(
            valueListenable: VisitorsService.count,
            builder: (context, n, _) => tile(Icons.visibility_outlined, WaslColors.teal, 'زوّار ملفك',
                key: const ValueKey('quick-visitors'),
                sub: VisitorsService.on.value ? (n == 0 ? 'لا زوّار خلال 30 يوماً' : '$n زائر خلال 30 يوماً') : 'مطفأة · متبادلة وخاصة',
                onTap: () => _go(widget.onVisitors)),
          ),
          tile(Icons.qr_code_2_rounded, WaslColors.indigo, 'رمز QR الخاص بي',
              sub: 'من يمسحه يبدأ محادثتك فوراً', onTap: () => _go(widget.onMyQr)),
          const Divider(height: 1),
          sw(Icons.blur_on_rounded, WaslColors.violet, 'وضع التخفي', _ghost, (v) => unawaited(_ghostMode(v)),
              key: const ValueKey('quick-ghost'), sub: 'لا قراءة ولا «متصل» ولا «يكتب…» — دفعة واحدة'),
          sw(Icons.done_all_rounded, WaslColors.teal, 'إشعارات القراءة', PrivacyService.shareReads.value,
              (v) => unawaited(_setPriv('wasl_priv_reads', PrivacyService.shareReads, v))),
          sw(Icons.wifi_rounded, WaslColors.indigo, 'حالة الاتصال', PrivacyService.sharePresence.value,
              (v) => unawaited(_setPriv('wasl_priv_presence', PrivacyService.sharePresence, v))),
          const Divider(height: 1),
          sw(dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, WaslColors.info, 'المظهر الداكن', dark, (v) {
            unawaited(ThemeService.set(v ? ThemeMode.dark : ThemeMode.light));
            setState(() {});
          }),
          tile(widget.secure ? Icons.key_rounded : Icons.key_off_rounded,
              widget.secure ? WaslColors.teal : WaslColors.warning, 'مفتاح التشفير',
              sub: widget.secure ? 'جاهز · بصمته ونسخه الاحتياطي' : 'أكمله لتشفير رسائلك',
              onTap: () => _go(widget.onKey)),
          tile(Icons.settings_outlined, context.textSecondary, 'كل الإعدادات', onTap: () => _go(widget.onSettings)),
          const SizedBox(height: WaslSpace.sm),
        ]),
      ),
    );
  }
}
