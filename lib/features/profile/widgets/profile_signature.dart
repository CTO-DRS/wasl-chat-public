import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/studio/services/app_studio_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/features/chats/widgets/bubble_layout.dart' show WaslReducedMotion;

/// توقيع وصل للملف الشخصي (2026-12): الخاتم، هالة المدار، الكشيدة، الغلاف الحي.
/// عرض فقط — لا تخزين ولا شبكة.

/// لون ثابت لكل اسم (نفس الاسم = نفس اللون على كل الأجهزة)
Color profileSeedColor(String name) {
  var h = 0;
  for (final c in name.trim().runes) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  final hue = (h % 360).toDouble();
  return HSLColor.fromAHSL(1, hue, 0.55, 0.48).toColor();
}

/// الأحرف الأولى من أول كلمتين (حرف واحد إن كانت كلمة واحدة)
String profileInitials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '؟';
  final first = String.fromCharCode(parts.first.runes.first);
  if (parts.length == 1) return first;
  return '$first ${String.fromCharCode(parts[1].runes.first)}';
}

bool _motion(BuildContext context) =>
    AppStudioService.motionOn && !WaslReducedMotion.of(context);

/// «الخاتم»: بديل الصورة الشخصية — ختم عربي بحلقتين وحبّات حول الأحرف الأولى
class SealAvatar extends StatelessWidget {
  const SealAvatar({super.key, required this.name, this.radius = 52});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final seed = profileSeedColor(name);
    final deep = Color.lerp(seed, Colors.black, 0.35)!;
    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: CustomPaint(
        painter: _SealPainter(seed: seed, deep: deep),
        child: Center(
          child: Text(
            profileInitials(name),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 0.62,
              fontWeight: FontWeight.w900,
              height: 1.1,
              shadows: const [Shadow(color: Color(0x55000000), blurRadius: 6)],
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  _SealPainter({required this.seed, required this.deep});
  final Color seed;
  final Color deep;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [seed, deep],
          ).createShader(Offset.zero & size));
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1.4;
    canvas.drawCircle(c, r * 0.86, ink);
    canvas.drawCircle(c, r * 0.70, ink..strokeWidth = 0.8);
    // حبّات الختم بين الحلقتين
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.6);
    const n = 24;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * (r * 0.78), r * 0.022, dot);
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.seed != seed;
}

/// «هالة المدار»: حلقة رفيعة حول الصورة، تدور عليها نقطة ضوء حين يكون متصلاً
class OrbitRing extends StatefulWidget {
  const OrbitRing({
    super.key,
    required this.child,
    required this.color,
    this.online = false,
  });

  final Widget child;
  final Color color;
  final bool online;

  @override
  State<OrbitRing> createState() => _OrbitRingState();
}

class _OrbitRingState extends State<OrbitRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(OrbitRing old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.online && _motion(context);
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => CustomPaint(
        foregroundPainter: _OrbitRingPainter(
          t: _c.value,
          color: widget.color,
          online: widget.online,
        ),
        child: child,
      ),
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  _OrbitRingPainter(
      {required this.t, required this.color, required this.online});
  final double t;
  final Color color;
  final bool online;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1.5;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: online ? 0.55 : 0.18));
    if (!online) return;
    // ذيل ضوئي قصير خلف النقطة
    final a = -math.pi / 2 + t * 2 * math.pi;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
        rect,
        a - 0.9,
        0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            startAngle: a - 0.9,
            endAngle: a,
            colors: [color.withValues(alpha: 0), color],
            transform: const GradientRotation(0),
          ).createShader(rect));
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    canvas.drawCircle(
        p,
        6,
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawCircle(p, 3.6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_OrbitRingPainter old) =>
      old.t != t || old.online != online || old.color != color;
}

/// «الكشيدة»: تطويلة خطّية تحت الاسم — سماكة متناقصة وطرف مرفوع كذيل الفقاعة
class KashidaUnderline extends StatelessWidget {
  const KashidaUnderline({super.key, required this.color, this.width = 132});

  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size(width, 12),
          painter: _KashidaPainter(
              color: color,
              rtl: Directionality.of(context) == TextDirection.rtl),
        ),
      );
}

class _KashidaPainter extends CustomPainter {
  _KashidaPainter({required this.color, required this.rtl});
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (!rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width, h = size.height;
    // تبدأ عريضة من اليمين (بداية الكتابة) وتنتهي بطرف رفيع مرفوع يساراً
    final p = Path()
      ..moveTo(w * 0.96, h * 0.38)
      ..cubicTo(w * 0.7, h * 0.30, w * 0.3, h * 0.55, w * 0.06, h * 0.10)
      ..quadraticBezierTo(0, 0, w * 0.02, h * 0.22)
      ..cubicTo(w * 0.28, h * 0.95, w * 0.7, h * 0.86, w * 0.96, h * 0.9)
      // رأس مستدير كبداية ضربة القلم
      ..quadraticBezierTo(w, h * 0.64, w * 0.96, h * 0.38)
      ..close();
    canvas.drawPath(
        p,
        Paint()
          ..isAntiAlias = true
          ..shader = LinearGradient(
            colors: [color.withValues(alpha: 0.25), color],
          ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(_KashidaPainter old) =>
      old.color != color || old.rtl != rtl;
}

/// «الغلاف الحي»: حين لا توجد صورة خلفية — موجتان لونيتان من لون الشخص
/// تنسابان ببطء. تتوقف عند «تقليل الحركة».
class LivingCover extends StatefulWidget {
  const LivingCover({super.key, required this.seed});
  final Color seed;

  @override
  State<LivingCover> createState() => _LivingCoverState();
}

class _LivingCoverState extends State<LivingCover>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 14));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motion(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.seed;
    final hsl = HSLColor.fromColor(s);
    final a = hsl.withHue((hsl.hue + 40) % 360).toColor();
    final b = hsl.withHue((hsl.hue + 320) % 360).withLightness(0.32).toColor();
    final base = Color.lerp(s, Colors.black, 0.45)!;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 2 * math.pi;
        return DecoratedBox(
          decoration: BoxDecoration(color: base),
          child: Stack(fit: StackFit.expand, children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(math.cos(t) * 0.7, -0.3 + math.sin(t) * 0.4),
                  radius: 1.1,
                  colors: [a.withValues(alpha: 0.85), a.withValues(alpha: 0)],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-math.cos(t) * 0.8, 0.5 - math.sin(t) * 0.3),
                  radius: 1.0,
                  colors: [s.withValues(alpha: 0.9), s.withValues(alpha: 0)],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(math.sin(t) * 0.6, 0.9),
                  radius: 0.9,
                  colors: [b.withValues(alpha: 0.8), b.withValues(alpha: 0)],
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// أرقام «خيط العلاقة» — كلها مما يراه المستخدم أصلاً في محادثته
class RelationStats {
  const RelationStats({
    this.firstAt,
    this.messages = 0,
    this.media = 0,
    this.groups = 0,
  });
  final DateTime? firstAt;
  final int messages;
  final int media;
  final int groups;
}

/// «خيط العلاقة»: خيط وصل نفسه بخرزات — أول رسالة، الرسائل، الوسائط، المجموعات.
/// null = تحميل (خيط باهت بلا أرقام).
class RelationThread extends StatelessWidget {
  const RelationThread({super.key, required this.stats, required this.color});

  final RelationStats? stats;
  final Color color;

  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static String count(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)} م';
    if (n >= 10000) return '${(n / 1000).round()} ألف';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)} ألف';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final first = s?.firstAt;
    final beads = <(String, String)>[
      (
        first == null ? '—' : '${_months[first.month - 1]} ${first.year}',
        s == null || first != null ? 'أول رسالة' : 'بداية حكايتكما',
      ),
      (s == null ? '—' : count(s.messages), 'رسالة'),
      (s == null ? '—' : count(s.media), 'وسائط'),
      (s == null ? '—' : count(s.groups), 'مجموعة مشتركة'),
    ];
    final label = s == null
        ? 'خيط العلاقة قيد التحميل'
        : [
            if (first != null) 'أول رسالة ${beads[0].$1}',
            '${s.messages} رسالة',
            '${s.media} وسائط',
            '${s.groups} مجموعة مشتركة',
          ].join('، ');
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: WaslSpace.lg, vertical: WaslSpace.md),
        child: CustomPaint(
          painter: _ThreadPainter(
              color: color, beads: beads.length, loading: s == null),
          child: Row(children: [
            for (final b in beads)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(b.$1,
                          maxLines: 1,
                          style: const TextStyle(
                              fontSize: WaslFont.title,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 2),
                    Text(b.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: WaslFont.caption,
                            color: context.textTertiary)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _ThreadPainter extends CustomPainter {
  _ThreadPainter(
      {required this.color, required this.beads, required this.loading});
  final Color color;
  final int beads;
  final bool loading;

  @override
  void paint(Canvas canvas, Size size) {
    const y = 8.0;
    final step = size.width / beads;
    final a = Offset(step / 2, y), b = Offset(size.width - step / 2, y);
    final line = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    if (loading) {
      canvas.drawLine(a, b, line..color = color.withValues(alpha: 0.18));
    } else {
      // الخيط يمتلئ من البداية (يمين في RTL) — مثل خيط الفقاعات
      line.shader = LinearGradient(colors: [
        color.withValues(alpha: 0.35),
        color,
      ]).createShader(Rect.fromPoints(a, b + const Offset(0, 1)));
      canvas.drawLine(a, b, line);
    }
    for (var i = 0; i < beads; i++) {
      final c = Offset(step / 2 + step * i, y);
      canvas.drawCircle(
          c, 6, Paint()..color = color.withValues(alpha: loading ? 0.2 : 1));
      if (!loading) canvas.drawCircle(c, 2.4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_ThreadPainter old) =>
      old.color != color || old.loading != loading || old.beads != beads;
}
