import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/chats_list/services/pulse_service.dart';
import 'package:wasl_chat/shared/theme.dart';

/// رأس «النبض» الكبير أعلى قائمة المحادثات (2026-12).
///
/// تحية بالوقت + العنوان الكبير، ثم سطر النبض الحي (الأهم الآن، تفتحه
/// الضغطة)، ثم حقل واحد «ابحث أو اسأل وصل» يجمع البحث وأسئلة الأرشيف
/// وزر ✦ لوصل AI. يمر مع التمرير، والشريط العلوي المصغّر يظهر بدلاً منه.
class PulseHeader extends StatelessWidget {
  const PulseHeader({
    super.key,
    required this.pulse,
    required this.onPulseTap,
    required this.onOmniTap,
    required this.onAiTap,
  });

  final Pulse pulse;
  final VoidCallback? onPulseTap;
  final VoidCallback onOmniTap;
  final VoidCallback onAiTap;

  static Color toneColor(PulseTone t) => switch (t) {
        PulseTone.calm => WaslColors.teal,
        PulseTone.info => WaslColors.info,
        PulseTone.attention => WaslColors.violet,
        PulseTone.danger => WaslColors.danger,
        PulseTone.offline => WaslColors.warning,
      };

  @override
  Widget build(BuildContext context) {
    final c = toneColor(pulse.tone);
    final live = pulse.tone != PulseTone.calm;
    return Padding(
      key: const ValueKey('pulse-header'),
      padding: const EdgeInsets.fromLTRB(WaslSpace.lg, 0, WaslSpace.lg, WaslSpace.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(pulse.greeting,
            style: TextStyle(fontSize: WaslFont.body, color: context.textTertiary, fontWeight: FontWeight.w600)),
        const Text('المحادثات',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.15)),
        const SizedBox(height: WaslSpace.sm),
        // سطر النبض
        Material(
          key: const ValueKey('pulse-line'),
          color: c.withValues(alpha: 0.10),
          shape: StadiumBorder(side: BorderSide(color: c.withValues(alpha: 0.28), width: 0.8)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPulseTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WaslSpace.md, vertical: 7),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _dot(c, live),
                const SizedBox(width: WaslSpace.sm),
                Flexible(
                  child: Text(pulse.line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: WaslFont.meta, fontWeight: FontWeight.w700, color: context.textPrimary)),
                ),
                if (onPulseTap != null) ...[
                  const SizedBox(width: WaslSpace.xs),
                  Icon(Icons.chevron_left_rounded, size: 18, color: c),
                ],
              ]),
            ),
          ),
        ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.25, end: 0, curve: Curves.easeOutCubic),
        const SizedBox(height: WaslSpace.md),
        // الحقل الشامل
        Material(
          key: const ValueKey('omni-field'),
          color: context.glass,
          shape: StadiumBorder(side: BorderSide(color: context.hairline, width: 0.6)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onOmniTap,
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
                Tooltip(
                  message: 'وصل AI',
                  child: InkResponse(
                    key: const ValueKey('omni-ai'),
                    onTap: onAiTap,
                    radius: 24,
                    child: Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsetsDirectional.only(end: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [
                          WaslColors.violet.withValues(alpha: 0.28),
                          WaslColors.indigo.withValues(alpha: 0.18),
                        ]),
                      ),
                      child: const Icon(Icons.auto_awesome, size: 20, color: WaslColors.violet),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _dot(Color c, bool live) {
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
    if (!live) return dot;
    return dot
        .animate(onPlay: (a) => a.repeat(reverse: true))
        .scaleXY(begin: 0.8, end: 1.25, duration: 900.ms, curve: Curves.easeInOut)
        .fade(begin: 0.55, end: 1, duration: 900.ms);
  }
}

/// صورتك بحلقة الأمان: تركوازية والمفتاح مفعّل، كهرمانية حين يحتاج انتباهك
class SecuritySeal extends StatelessWidget {
  const SecuritySeal({super.key, required this.child, required this.secure, required this.onTap});
  final Widget child;
  final bool secure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ring = secure ? WaslColors.teal : WaslColors.warning;
    return Tooltip(
      message: secure ? 'ملفك والإعدادات · التشفير مفعّل' : 'ملفك والإعدادات · مفتاح التشفير يحتاجك',
      child: InkResponse(
        key: const ValueKey('security-seal'),
        onTap: onTap,
        radius: 26,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: [ring, ring.withValues(alpha: 0.35), ring]),
            ),
            child: Container(
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).scaffoldBackgroundColor),
              child: child,
            ),
          ),
          if (!secure)
            const PositionedDirectional(
              end: -2,
              bottom: -2,
              child: CircleAvatar(
                radius: 8,
                backgroundColor: WaslColors.warning,
                child: Icon(Icons.priority_high_rounded, size: 11, color: Colors.black),
              ),
            ),
        ]),
      ),
    );
  }
}
