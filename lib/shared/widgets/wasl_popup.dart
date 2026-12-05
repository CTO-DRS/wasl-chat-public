import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/shared/theme.dart';

/// آخر نقطة لمسها المستخدم — منها تتمدّد البطاقة العائمة وإليها تعود.
class WaslTapOrigin {
  WaslTapOrigin._();
  static Offset? last;
  static bool _on = false;

  /// يُستدعى مرة في main: يسجّل موضع كل لمسة دون أن يستهلكها
  static void install() {
    if (_on) return;
    _on = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute((e) {
      if (e is PointerDownEvent) last = e.position;
    });
  }
}

/// بديل موحّد لـ showModalBottomSheet (2026-12): بطاقة عائمة منفصلة عن الحواف،
/// زواياها كلها مستديرة، تتمدّد من مكان اللمسة وتعود إليه، وتعلو لوحة المفاتيح.
/// نفس توقيع الورقة السفلية حتى يكون الاستبدال آمناً؛ الوسائط الخاصة بالسحب تُتجاهل.
Future<T?> showWaslPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  ShapeBorder? shape,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool showDragHandle = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = false,
  Clip? clipBehavior,
  double? elevation,
  Color? barrierColor,
  BoxConstraints? constraints,
}) {
  HapticFeedback.selectionClick();
  final size = MediaQuery.sizeOf(context);
  final p = WaslTapOrigin.last;
  final origin = p == null
      ? Alignment.bottomCenter
      : Alignment(
          ((p.dx / size.width) * 2 - 1).clamp(-1.0, 1.0),
          ((p.dy / size.height) * 2 - 1).clamp(-1.0, 1.0),
        );
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    barrierDismissible: isDismissible,
    barrierLabel: 'إغلاق',
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.30),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (ctx, _, _) => _PopupFrame(
      background: backgroundColor ?? ctx.surfaceAlt,
      maxWidth: constraints?.maxWidth,
      child: Builder(builder: builder),
    ),
    transitionBuilder: (ctx, anim, _, child) {
      final a = CurvedAnimation(
          parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      // الخلفية تضبُب تدريجياً مع ظهور البطاقة، فتبقى الشاشة حاضرة لكن هادئة
      return Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: a,
              builder: (_, _) => BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10 * a.value, sigmaY: 10 * a.value),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1).animate(a),
            alignment: origin,
            child: child,
          ),
        ),
      ]);
    },
  );
}

class _PopupFrame extends StatelessWidget {
  const _PopupFrame({required this.background, required this.child, this.maxWidth});
  final Color background;
  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final bottom = mq.viewInsets.bottom > 0
        ? mq.viewInsets.bottom + WaslSpace.sm
        : mq.viewPadding.bottom + WaslSpace.xl;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          WaslSpace.lg, mq.viewPadding.top + WaslSpace.xl, WaslSpace.lg, bottom),
      // وسط الشاشة (ووسط المساحة فوق لوحة المفاتيح إن ظهرت)
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth ?? 440),
          child: Material(
            color: background,
            elevation: 8,
            shadowColor: Colors.black38,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(WaslRadius.xxl),
              side: BorderSide(color: context.hairline, width: 0.6),
            ),
            clipBehavior: Clip.antiAlias,
            // الورقة القديمة كانت تحسب حشوة الإيماءات بنفسها؛ البطاقة تعلوها أصلاً
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              removeTop: true,
              child: MediaQuery.removeViewInsets(
                context: context,
                removeBottom: true,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  // توقيع وصل: كشيدة متدرّجة صغيرة أعلى كل بطاقة
                  Padding(
                    padding: const EdgeInsets.only(top: WaslSpace.sm),
                    child: Container(
                      width: 28,
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: WaslColors.gradient,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Flexible(child: child),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
