import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/studio/services/app_studio_service.dart';

/// 2.5.0: الحركة تتوقف أيضاً حين يطلب نظام التشغيل «تقليل الحركة»
/// (إمكانية الوصول) — لا فقط من خيار الاستوديو.
bool _motionAllowed(BuildContext context) =>
    AppStudioService.motionOn &&
    !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

/// الحركة (المرحلة 5 — v0.14.0): بدائل دخول خفيفة موحّدة — ظهور بانزلاق
/// وتلاشٍ للفقاعات والقوائم، مع ذاكرة «شُوهد سابقاً» حتى لا تُعاد الحركة عند
/// كل إعادة بناء للقائمة (فقط للعناصر الجديدة فعلاً).
///
/// الاستخدام النمطي داخل شاشة بها عناصر تتغير:
/// ```dart
/// final firstTime = _seenIds.add(id); // في build — إضافة صامتة لا setState
/// child = firstTime ? MotionBubble(child: child) : child;
/// ```

/// ظهور بانزلاق خفيف من الأسفل مع تلاشٍ (260ms).
class MotionBubble extends StatelessWidget {
  const MotionBubble({super.key, required this.child, this.mine = false});
  final Widget child;

  /// اتجاه البدء: رسائلي تنزلق من الأسفل، والأخرى من أعلى قليلاً.
  final bool mine;

  @override
  Widget build(BuildContext context) {
    // استوديو التطبيق (1.13.0): «الحركة متوقفة» تعرض العنصر مباشرة
    if (!_motionAllowed(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, t, w) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * (mine ? 14 : -14)),
          child: w,
        ),
      ),
      child: child,
    );
  }
}

/// ظهور متدرج بعناصر القائمة: تلاشٍ + إزاحة، بتأخير بحسب الموضع (حتى 10 عناصر)
/// — للقوائم التي تُبنى من جديد عند الفتح (الأحداث، نتائج البحث).
class MotionStagger extends StatelessWidget {
  const MotionStagger({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // استوديو التطبيق (1.13.0): «الحركة متوقفة» تعرض العنصر مباشرة
    if (!_motionAllowed(context)) return child;
    final delay = (index.clamp(0, 10)) * 28;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 240 + delay),
      curve: const Interval(0, 1, curve: Curves.easeOutCubic),
      builder: (context, t, w) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - t) * 10), child: w),
      ),
      child: child,
    );
  }
}

/// ظهور بالتكبير للأزرار العائمة والشرائح (0.85→1 مع تلاشٍ).
class MotionScaleIn extends StatelessWidget {
  const MotionScaleIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // استوديو التطبيق (1.13.0): «الحركة متوقفة» تعرض العنصر مباشرة
    if (!_motionAllowed(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, t, w) =>
          Opacity(opacity: t.clamp(0, 1), child: Transform.scale(scale: t, child: w)),
      child: child,
    );
  }
}

/// توقيع وصل (2026-12): «المدار» — عند إرسال رسالة تدور نقطة ضوء قصيرة حول
/// حافة الفقاعة دورة واحدة ثم تذوب (مستوحاة من حلقة شخصية وصول). [inset]
/// هوامش الفقاعة داخل الإطار، و[radius] نصف قطر زواياها.
class OrbitSweep extends StatelessWidget {
  const OrbitSweep({
    super.key,
    required this.child,
    required this.color,
    this.radius = 18,
    this.inset = EdgeInsets.zero,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsets inset;

  static const duration = Duration(milliseconds: 1100);

  @override
  Widget build(BuildContext context) {
    if (!_motionAllowed(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeInOutCubic,
      child: child,
      builder: (context, t, w) => CustomPaint(
        foregroundPainter: t >= 1
            ? null
            : _OrbitPainter(t: t, color: color, radius: radius, inset: inset),
        child: w,
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(
      {required this.t,
      required this.color,
      required this.radius,
      required this.inset});

  final double t;
  final Color color;
  final double radius;
  final EdgeInsets inset;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = inset.deflateRect(Offset.zero & size);
    if (rect.width <= 0 || rect.height <= 0) return;
    final r = radius.clamp(0.0, rect.shortestSide / 2);
    final path = Path()..addRRect(RRect.fromRectXY(rect, r, r));
    final metric = path.computeMetrics().first;
    final len = metric.length;
    final seg = len * 0.16;
    final head = len * t;
    // يذوب في آخر 30% من الدورة
    final fade = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3);
    final piece = head - seg >= 0
        ? metric.extractPath(head - seg, head)
        : (metric.extractPath(len + head - seg, len)
          ..addPath(metric.extractPath(0, head), Offset.zero));
    canvas.drawPath(
        piece,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.35 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawPath(
        piece,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.95 * fade));
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.t != t || old.color != color;
}
