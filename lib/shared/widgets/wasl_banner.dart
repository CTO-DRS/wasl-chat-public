import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/statuses/screens/statuses_screen.dart' show TaifArcPainter;
import 'package:wasl_chat/features/chats_list/services/pulse_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/common.dart';

/// أحد أقرب الناس على خيوط البانر
class BannerPal {
  const BannerPal(
      {required this.name, this.url, this.hot = false, this.taif = false, this.taifLife = 1, required this.onTap});
  final String name;
  final String? url;

  /// عنده «طيف» لم تره — حلقة قوس متدرج بطول عمره الباقي، والنقر يفتحه
  final bool taif;
  final double taifLife;

  /// وصلت منه رسالة لم تُقرأ — تمشي نبضة على خيطه
  final bool hot;
  final VoidCallback onTap;
}

/// «بانر وصل» (2026-12) — هوية أعلى المحادثات، بفكرة رشيد:
/// صورتك بحلقة مضيئة وختم التشفير، اسمك وحالتك ونبذتك، وسماء تتبدل بوقت
/// اليوم. بلا كرة: «وصل» بخط كبير شفاف، خيط الكشيدة (توقيع وصل)، وخيوط
/// علاقة إلى أقرب الناس تمشي عليها نبضة حين تصل رسالة. في الأسفل سطر النبض
/// والتاريخ الهجري والصلاة القادمة، والسهم يطوي البطاقات الصغيرة.
class WaslBanner extends StatefulWidget {
  const WaslBanner({
    super.key,
    required this.name,
    required this.avatarUrl,
    required this.verified,
    required this.bio,
    required this.secure,
    required this.online,
    required this.greeting,
    required this.pulse,
    required this.onPulseTap,
    required this.pals,
    required this.onMe,
    this.onTaif,
    this.myTaif = false,
    required this.onProfileMenu,
    required this.onSaved,
    required this.onQr,
    required this.focusLabel,
    required this.onFocus,
    required this.hijri,
    required this.onHijri,
    required this.prayer,
    required this.onPrayer,
    required this.expanded,
    required this.onToggle,
    this.now,
  });

  final String name;
  final String? avatarUrl;
  final bool verified;
  final String bio;
  final bool secure;
  final bool online;
  final String greeting;
  final Pulse pulse;
  final VoidCallback? onPulseTap;
  final List<BannerPal> pals;
  final VoidCallback onMe;

  /// «طيف»: زر + على صورتك (أو ضغطة مطوّلة) يفتح طيفك أو ينشر جديداً
  final VoidCallback? onTaif;
  final bool myTaif;
  final VoidCallback onProfileMenu;
  final VoidCallback onSaved;
  final VoidCallback onQr;
  final String? focusLabel;
  final VoidCallback onFocus;
  final String hijri;
  final VoidCallback onHijri;
  final String? prayer;
  final VoidCallback onPrayer;
  final bool expanded;
  final VoidCallback onToggle;
  final DateTime? now;

  @override
  State<WaslBanner> createState() => _WaslBannerState();
}

class _WaslBannerState extends State<WaslBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _flow =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  static const _h = 214.0;
  static const _me = Offset(.155, .47);
  static const _palPos = [Offset(.43, .28), Offset(.48, .52), Offset(.41, .75)];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncFlow();
  }

  @override
  void didUpdateWidget(WaslBanner old) {
    super.didUpdateWidget(old);
    _syncFlow();
  }

  void _syncFlow() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hot = widget.pals.any((p) => p.hot);
    if (hot && !reduce) {
      if (!_flow.isAnimating) _flow.repeat();
    } else {
      _flow.stop();
      _flow.value = .68;
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final pals = w.pals.take(3).toList();
    // البانر لوحة بأبعاد ثابتة: تكبير الخط يُقيَّد فيها (والقائمة تكبر كاملة)
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Padding(
      key: const ValueKey('wasl-banner'),
      padding: const EdgeInsets.fromLTRB(WaslSpace.md, WaslSpace.xs, WaslSpace.md, 0),
      child: SizedBox(
        height: _h,
        child: LayoutBuilder(builder: (context, k) {
          final width = k.maxWidth;
          Widget at(Offset f, double size, Widget child) => Positioned(
              left: f.dx * width - size / 2, top: f.dy * _h - size / 2, width: size, height: size, child: child);
          return RepaintBoundary(
            child: AnimatedBuilder(
              animation: _flow,
              builder: (context, child) => CustomPaint(
                painter: _BannerPainter(
                  hour: (w.now ?? DateTime.now()).hour,
                  me: _me,
                  pals: [for (var i = 0; i < pals.length; i++) (_palPos[i], pals[i].hot)],
                  flow: _flow.value,
                ),
                child: child,
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Stack(children: [
                  // زر الملف (مكان الشعار) + التحية
                  Positioned(
                    right: 14,
                    top: 12,
                    child: Row(children: [
                      _GlassButton(
                        key: const ValueKey('banner-profile-menu'),
                        icon: Icons.manage_accounts_rounded,
                        tooltip: 'ملفك: الحالة والخصوصية والإعدادات',
                        size: 40,
                        gradient: true,
                        onTap: w.onProfileMenu,
                      ),
                      const SizedBox(width: 8),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('وصل شات',
                            style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, height: 1.2)),
                        InkWell(
                          key: const ValueKey('banner-hijri'),
                          onTap: w.onHijri,
                          child: Text('${w.greeting} · ${w.hijri}',
                              style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 11.5, height: 1.25)),
                        ),
                      ]),
                    ]),
                  ),
                  // أزرار زجاجية
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(children: [
                        _GlassButton(
                          key: const ValueKey('banner-saved'),
                          icon: Icons.bookmark_outline_rounded,
                          tooltip: 'رسائلي المحفوظة',
                          color: const Color(0xFF5EEAD4),
                          onTap: w.onSaved,
                        ),
                        _GlassButton(
                          key: const ValueKey('banner-qr'),
                          icon: Icons.qr_code_scanner_rounded,
                          tooltip: 'امسح رمز QR',
                          onTap: w.onQr,
                        ),
                        _GlassButton(
                          key: const ValueKey('banner-focus'),
                          icon: w.focusLabel != null ? Icons.do_not_disturb_on_rounded : Icons.dark_mode_outlined,
                          tooltip: w.focusLabel != null ? 'حالتك: ${w.focusLabel} · اضغط للإيقاف' : 'وضع التركيز',
                          color: w.focusLabel != null ? WaslColors.warning : Colors.white,
                          active: w.focusLabel != null,
                          onTap: w.onFocus,
                        ),
                      ]),
                    ),
                  ),
                  // صورتك + ختم الأمان
                  at(_me, 76, _MeSeal(url: w.avatarUrl, name: w.name, secure: w.secure, onTap: w.onMe, onTaif: w.onTaif, myTaif: w.myTaif)),
                  // الاسم والحالة والنبذة
                  Positioned(
                    right: 16,
                    width: width * .42,
                    top: _h * .33,
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          if (w.verified) ...[
                            const Icon(Icons.verified_rounded, color: Color(0xFF38BDF8), size: 16),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(w.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                          ),
                        ]),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(child: Text(
                            w.focusLabel ?? (w.online ? 'متصل الآن' : 'بلا اتصال'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: w.focusLabel != null
                                    ? WaslColors.warning
                                    : w.online
                                        ? const Color(0xFF4ADE80)
                                        : Colors.white60,
                                fontSize: 12,
                                fontWeight: FontWeight.w700),
                          )),
                          const SizedBox(width: 5),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: w.focusLabel != null
                                  ? WaslColors.warning
                                  : w.online
                                      ? const Color(0xFF22C55E)
                                      : Colors.white38,
                            ),
                          ),
                        ]),
                        if (w.bio.trim().isNotEmpty)
                          Text('«${w.bio.trim()}»',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 11.5)),
                      ]),
                    ),
                  ),
                  // أقرب الناس على الخيوط
                  for (var i = 0; i < pals.length; i++)
                    at(_palPos[i], 36, _PalDot(pal: pals[i])),
                  // السطر السفلي
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Row(children: [
                      Flexible(
                        child: _Pill(
                          key: const ValueKey('banner-pulse'),
                          icon: _pulseIcon(w.pulse.tone),
                          text: w.pulse.line,
                          color: _toneColor(w.pulse.tone),
                          onTap: w.onPulseTap,
                        ),
                      ),
                      if (w.prayer != null)
                        _Pill(
                          key: const ValueKey('banner-prayer'),
                          icon: Icons.mosque_outlined,
                          text: w.prayer!,
                          color: WaslColors.warning,
                          onTap: w.onPrayer,
                        ),
                      const SizedBox(width: 4),
                      _GlassButton(
                        key: const ValueKey('banner-toggle'),
                        icon: w.expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        tooltip: w.expanded ? 'إخفاء البطاقات' : 'إظهار البطاقات',
                        size: 30,
                        onTap: w.onToggle,
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          );
        }),
      ),
    ),
    );
  }

  static Color _toneColor(PulseTone t) => switch (t) {
        PulseTone.calm => const Color(0xFF5EEAD4),
        PulseTone.info => const Color(0xFF7DD3FC),
        PulseTone.attention => const Color(0xFFC4B5FD),
        PulseTone.danger => const Color(0xFFFCA5A5),
        PulseTone.offline => WaslColors.warning,
      };

  static IconData _pulseIcon(PulseTone t) => switch (t) {
        PulseTone.calm => Icons.done_all_rounded,
        PulseTone.info => Icons.mark_chat_unread_outlined,
        PulseTone.attention => Icons.hourglass_bottom_rounded,
        PulseTone.danger => Icons.gpp_maybe_rounded,
        PulseTone.offline => Icons.cloud_off_rounded,
      };
}

class _MeSeal extends StatelessWidget {
  const _MeSeal(
      {required this.url, required this.name, required this.secure, required this.onTap, this.onTaif, this.myTaif = false});
  final VoidCallback? onTaif;
  final bool myTaif;
  final String? url;
  final String name;
  final bool secure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final seal = secure ? const Color(0xFF0F766E) : WaslColors.warning;
    return Tooltip(
      message: secure ? 'ملفك · التشفير مفعّل' : 'ملفك · مفتاح التشفير يحتاجك',
      child: InkResponse(
        key: const ValueKey('security-seal'),
        onTap: onTap,
        onLongPress: onTaif,
        radius: 40,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(colors: [
                Color(0xFF22D3EE),
                Color(0xFF8B5CF6),
                Color(0xFFF59E0B),
                Color(0xFF22D3EE),
              ]),
              boxShadow: [BoxShadow(color: const Color(0xFF22D3EE).withValues(alpha: .45), blurRadius: 16)],
            ),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0B0F2E)),
              child: UserAvatar(name: name, url: url, radius: 31),
            ),
          ),
          Positioned(
            bottom: -1,
            right: -1,
            child: Container(
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(
                color: seal,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF0B0F2E), width: 2),
              ),
              child: Icon(secure ? Icons.lock_rounded : Icons.priority_high_rounded,
                  color: secure ? Colors.white : Colors.black, size: 12),
            ),
          ),
          if (onTaif != null)
            Positioned(
              bottom: -1,
              left: -1,
              child: Semantics(
                button: true,
                label: myTaif ? 'طيفي' : 'أضف طيفاً',
                child: GestureDetector(
                  onTap: onTaif,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF22D3EE)]),
                      border: Border.all(color: const Color(0xFF0B0F2E), width: 2),
                    ),
                    child: Icon(myTaif ? Icons.auto_awesome_rounded : Icons.add_rounded,
                        size: 14, color: Colors.white),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _PalDot extends StatelessWidget {
  const _PalDot({required this.pal});
  final BannerPal pal;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: pal.taif
          ? '${pal.name} · طيف جديد'
          : pal.hot
              ? '${pal.name} · رسالة جديدة'
              : pal.name,
      child: InkResponse(
        onTap: pal.onTap,
        radius: 22,
        child: CustomPaint(
          foregroundPainter: pal.taif
              ? TaifArcPainter(life: pal.taifLife, bright: true, track: Colors.white24)
              : null,
          child: Container(
            padding: EdgeInsets.all(pal.taif ? 3.5 : 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pal.taif
                  ? Colors.transparent
                  : pal.hot
                      ? const Color(0xFF5EEAD4)
                      : Colors.white.withValues(alpha: .25),
              boxShadow: pal.hot || pal.taif
                  ? [BoxShadow(color: const Color(0xFF5EEAD4).withValues(alpha: .55), blurRadius: 10)]
                  : null,
            ),
            child: UserAvatar(name: pal.name, url: pal.url, radius: 15),
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = Colors.white,
    this.size = 34,
    this.gradient = false,
    this.active = false,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;
  final double size;
  final bool gradient;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: InkResponse(
            onTap: onTap,
            radius: size * .7,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: gradient ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: gradient ? BorderRadius.circular(12) : null,
                gradient: gradient
                    ? const LinearGradient(colors: [Color(0xFF22D3EE), Color(0xFF8B5CF6)])
                    : null,
                color: gradient ? null : (active ? color.withValues(alpha: .2) : Colors.white.withValues(alpha: .08)),
                border: gradient ? null : Border.all(color: (active ? color : Colors.white).withValues(alpha: .25)),
              ),
              child: Icon(icon, size: size * .52, color: gradient ? Colors.white : color),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.icon, required this.text, required this.color, this.onTap});
  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 5),
      child: Material(
        color: Colors.black.withValues(alpha: .32),
        shape: StadiumBorder(side: BorderSide(color: color.withValues(alpha: .45))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// سماء البانر بوقت اليوم + «وصل» الشفافة + خيط الكشيدة + خيوط العلاقة
class _BannerPainter extends CustomPainter {
  _BannerPainter({required this.hour, required this.me, required this.pals, required this.flow});
  final int hour;
  final Offset me;
  final List<(Offset, bool)> pals;
  final double flow;

  List<Color> get _sky {
    if (hour >= 4 && hour < 7) return const [Color(0xFF14123A), Color(0xFF3B1F5C), Color(0xFF7C3A2D)]; // فجر
    if (hour >= 7 && hour < 16) return const [Color(0xFF0B0F2E), Color(0xFF1B1550), Color(0xFF0E3B4A)]; // نهار
    if (hour >= 16 && hour < 19) return const [Color(0xFF1A1036), Color(0xFF4C1D57), Color(0xFF7A2E1F)]; // غروب
    return const [Color(0xFF05070F), Color(0xFF0D1030), Color(0xFF111A3A)]; // ليل
  }

  Color get _sun => hour >= 7 && hour < 16
      ? const Color(0xFF22D3EE)
      : hour >= 19 || hour < 4
          ? const Color(0xFFC7D2FE)
          : const Color(0xFFF59E0B);

  @override
  void paint(Canvas cv, Size sz) {
    final rect = Offset.zero & sz;
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(26));
    cv.save();
    cv.clipRRect(r);
    cv.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _sky)
              .createShader(rect));
    final sunAt = Offset(sz.width * .9, sz.height * .05);
    cv.drawCircle(
        sunAt,
        sz.height * .9,
        Paint()
          ..shader = RadialGradient(colors: [_sun.withValues(alpha: .2), Colors.transparent])
              .createShader(Rect.fromCircle(center: sunAt, radius: sz.height * .9)));
    // «وصل» بخط كبير شفاف
    final tp = TextPainter(
      text: TextSpan(
          text: 'وصـــل',
          style: TextStyle(
              fontSize: 120,
              fontWeight: FontWeight.w900,
              fontFamilyFallback: const ['Noto Sans Arabic'],
              color: Colors.white.withValues(alpha: .045))),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(cv, Offset(sz.width * .5 - tp.width / 2, sz.height * .5 - tp.height / 2));
    // نجوم ليلاً وفجراً
    if (hour >= 19 || hour < 7) {
      final rnd = math.Random(7);
      for (var i = 0; i < 26; i++) {
        cv.drawCircle(
            Offset(rnd.nextDouble() * sz.width, rnd.nextDouble() * sz.height * .7),
            rnd.nextDouble() * 1.1 + .3,
            Paint()..color = Colors.white.withValues(alpha: .25 + rnd.nextDouble() * .3));
      }
    }
    // خيط الكشيدة
    for (var k = 0; k < 3; k++) {
      final y = sz.height * (.80 + k * .05);
      final path = Path()..moveTo(-10, y);
      path.cubicTo(sz.width * .25, y - 30 + k * 8, sz.width * .55, y + 22 - k * 6, sz.width + 10, y - 18);
      cv.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.2 - k * .6
            ..shader = LinearGradient(colors: [
              const Color(0xFF22D3EE).withValues(alpha: 0),
              const Color(0xFF22D3EE).withValues(alpha: .7 - k * .2),
              const Color(0xFFA78BFA).withValues(alpha: .6 - k * .2),
            ]).createShader(rect));
    }
    // خيوط العلاقة
    final m = Offset(me.dx * sz.width, me.dy * sz.height);
    for (var i = 0; i < pals.length; i++) {
      final (pos, hot) = pals[i];
      final q = Offset(pos.dx * sz.width, pos.dy * sz.height);
      final ctrl = Offset((m.dx + q.dx) / 2, math.min(m.dy, q.dy) - 40 + i * 30);
      final path = Path()
        ..moveTo(m.dx, m.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, q.dx, q.dy);
      cv.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = hot ? 1.6 : 1
            ..color = (hot ? const Color(0xFF5EEAD4) : Colors.white).withValues(alpha: hot ? .55 : .16));
      if (hot) {
        // النبضة تسير من صاحبها إليك
        final metric = path.computeMetrics().first;
        final t = metric.getTangentForOffset(metric.length * (1 - flow))!.position;
        cv.drawCircle(t, 7, Paint()..color = const Color(0xFF5EEAD4).withValues(alpha: .25));
        cv.drawCircle(t, 3, Paint()..color = const Color(0xFF99F6E4));
      }
    }
    cv.restore();
    cv.drawRRect(
        r.deflate(.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(colors: [const Color(0xFF22D3EE), const Color(0xFF8B5CF6), _sun])
              .createShader(rect));
  }

  @override
  bool shouldRepaint(_BannerPainter o) =>
      o.flow != flow || o.hour != hour || o.pals.length != pals.length;
}

/// البطاقات الصغيرة تحت البانر — كل بطاقة تظهر فقط حين يكون فيها شيء
class GlanceRow extends StatelessWidget {
  const GlanceRow({super.key, required this.items});
  final List<GlanceItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: SizedBox(
      key: const ValueKey('glance-row'),
      height: 104,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: WaslSpace.lg),
        children: [for (final i in items) _GlanceCard(item: i)],
      ),
    ),
    );
  }
}

class GlanceItem {
  const GlanceItem(this.icon, this.color, this.big, this.small, this.onTap);
  final IconData icon;
  final Color color;
  final String big;
  final String small;
  final VoidCallback onTap;
}

class _GlanceCard extends StatelessWidget {
  const _GlanceCard({required this.item});
  final GlanceItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10, top: 6, bottom: 4),
      child: Material(
        color: context.surfaceAlt,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18), side: BorderSide(color: context.hairline)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: item.onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 108, maxWidth: 176),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: IntrinsicWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                      color: item.color.withValues(alpha: .18), borderRadius: BorderRadius.circular(9)),
                  child: Icon(item.icon, size: 16, color: item.color),
                ),
                const Spacer(),
                Container(width: 6, height: 6, decoration: BoxDecoration(color: item.color, shape: BoxShape.circle)),
              ]),
              const Spacer(),
              Text(item.big,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: context.textPrimary)),
              Text(item.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: context.textTertiary)),
            ])),
          ),
        ),
      ),
    );
  }
}

/// الحقل الشامل: بحث + أسئلة الأرشيف، والمايك داخله، وزر ✦
class OmniField extends StatelessWidget {
  const OmniField({super.key, required this.onTap, required this.onAi, this.onMic});
  final VoidCallback onTap;
  final VoidCallback onAi;
  final VoidCallback? onMic;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(WaslSpace.lg, WaslSpace.sm, WaslSpace.lg, 0),
      child: Material(
        key: const ValueKey('omni-field'),
        color: context.glass,
        shape: StadiumBorder(side: BorderSide(color: context.hairline, width: 0.6)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Row(children: [
              const SizedBox(width: WaslSpace.md),
              Icon(Icons.search_rounded, size: 22, color: context.textTertiary),
              const SizedBox(width: WaslSpace.sm),
              Expanded(
                child: Text('ابحث أو اسأل وصل…',
                    style: TextStyle(fontSize: WaslFont.body, color: context.textTertiary)),
              ),
              if (onMic != null)
                IconButton(
                  key: const ValueKey('omni-mic'),
                  tooltip: 'الأوامر الصوتية',
                  onPressed: onMic,
                  icon: Icon(Icons.mic_none_rounded, color: context.textSecondary),
                ),
              Tooltip(
                message: 'وصل AI',
                child: InkResponse(
                  key: const ValueKey('omni-ai'),
                  onTap: onAi,
                  radius: 24,
                  child: Container(
                    width: 38,
                    height: 38,
                    margin: const EdgeInsetsDirectional.only(end: 5),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [WaslColors.indigo, Color(0xFF8B5CF6)]),
                    ),
                    child: const Icon(Icons.auto_awesome, size: 19, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// فلاتر القائمة الذكية
enum ChatFilter { all, unread, waiting, pinned, groups }

class FilterChipsRow extends StatelessWidget {
  const FilterChipsRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.waiting,
    required this.archived,
    required this.onArchived,
  });
  final ChatFilter value;
  final ValueChanged<ChatFilter> onChanged;
  final int waiting;
  final int archived;
  final VoidCallback onArchived;

  @override
  Widget build(BuildContext context) {
    Widget chip(String t, {IconData? icon, bool on = false, int? n, required VoidCallback onTap, Key? key}) {
      final fg = on ? WaslColors.indigo : context.textSecondary;
      return Padding(
        key: key,
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: Material(
          color: on ? WaslColors.indigo.withValues(alpha: .18) : context.surfaceAlt,
          shape: StadiumBorder(
              side: BorderSide(color: on ? WaslColors.indigo.withValues(alpha: .6) : context.hairline)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 5)],
                Text(t,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: on && Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFFC7D2FE)
                            : fg)),
                if (n != null && n > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(color: WaslColors.teal, borderRadius: BorderRadius.circular(10)),
                    child: Text('$n',
                        style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      key: const ValueKey('filter-chips'),
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(WaslSpace.lg, 8, WaslSpace.lg, 2),
        children: [
          chip('الكل', on: value == ChatFilter.all, onTap: () => onChanged(ChatFilter.all)),
          chip('غير مقروء',
              icon: Icons.mark_chat_unread_outlined,
              on: value == ChatFilter.unread,
              onTap: () => onChanged(ChatFilter.unread)),
          chip('ينتظرك',
              key: const ValueKey('filter-waiting'),
              icon: Icons.hourglass_bottom_rounded,
              on: value == ChatFilter.waiting,
              n: waiting,
              onTap: () => onChanged(ChatFilter.waiting)),
          chip('المثبّتة',
              icon: Icons.push_pin_outlined,
              on: value == ChatFilter.pinned,
              onTap: () => onChanged(ChatFilter.pinned)),
          chip('مجموعات',
              icon: Icons.groups_2_outlined,
              on: value == ChatFilter.groups,
              onTap: () => onChanged(ChatFilter.groups)),
          if (archived > 0)
            chip('المؤرشفة',
                key: const ValueKey('filter-archived'),
                icon: Icons.archive_outlined,
                n: archived,
                onTap: onArchived),
        ],
      ),
    );
  }
}
