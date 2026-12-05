import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/chats/services/smart_guard_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/wasl_sheet.dart';

/// شريط «الحارس الذكي» داخل الفقاعة الواردة: سطر واحد هادئ، والتفاصيل بلمسة.
class GuardBanner extends StatelessWidget {
  const GuardBanner({super.key, required this.verdict, this.messageId});

  final GuardVerdict verdict;
  final String? messageId;

  Color get _color =>
      verdict.level == GuardLevel.danger ? WaslColors.danger : WaslColors.warning;

  @override
  Widget build(BuildContext context) {
    final c = _color;
    return Padding(
      padding: const EdgeInsets.only(bottom: WaslSpace.xs),
      child: Semantics(
        button: true,
        label: 'تنبيه الحارس الذكي: ${verdict.title}. اضغط للتفاصيل',
        excludeSemantics: true,
        child: Material(
          color: c.withValues(alpha: 0.14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WaslRadius.md),
            side: BorderSide(color: c.withValues(alpha: 0.45)),
          ),
          child: InkWell(
            key: const ValueKey('guard-banner'),
            borderRadius: BorderRadius.circular(WaslRadius.md),
            onTap: () => showGuardDetails(context, verdict, messageId: messageId),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: WaslSpace.sm, vertical: WaslSpace.xs),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.shield_rounded, size: 18, color: c),
                  const SizedBox(width: WaslSpace.xs),
                  Flexible(
                    child: Text(
                      verdict.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: c,
                          fontSize: WaslFont.meta,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: WaslSpace.xs),
                  Icon(Icons.info_outline_rounded, size: 16, color: c),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showGuardDetails(BuildContext context, GuardVerdict v,
    {String? messageId}) {
  final c = v.level == GuardLevel.danger ? WaslColors.danger : WaslColors.warning;
  return showWaslSheet<void>(
    context,
    title: 'الحارس الذكي',
    titleIcon: Icons.shield_rounded,
    children: (ctx) => [
      Padding(
        padding: const EdgeInsets.fromLTRB(
            WaslSpace.xl, WaslSpace.sm, WaslSpace.xl, WaslSpace.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v.title,
              style: TextStyle(
                  color: c, fontSize: WaslFont.titleLarge, fontWeight: FontWeight.w800)),
          if (v.detail != null) ...[
            const SizedBox(height: WaslSpace.xs),
            Text('\u200E${v.detail}',
                style: TextStyle(fontSize: WaslFont.meta, color: ctx.textTertiary)),
          ],
          const SizedBox(height: WaslSpace.md),
          Text(v.advice, style: const TextStyle(fontSize: WaslFont.bodyLarge, height: 1.6)),
          const SizedBox(height: WaslSpace.lg),
          Row(children: [
            const Icon(Icons.phone_android_rounded, size: 18, color: WaslColors.teal),
            const SizedBox(width: WaslSpace.sm),
            Expanded(
              child: Text('فُحصت على جهازك فقط. لم يُرسل شيء من رسائلك لأي خادم.',
                  style: TextStyle(fontSize: WaslFont.meta, color: ctx.textSecondary)),
            ),
          ]),
          const SizedBox(height: WaslSpace.lg),
          Row(children: [
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('فهمت'),
              ),
            ),
            if (messageId != null) ...[
              const SizedBox(width: WaslSpace.md),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    SmartGuardService.dismiss(messageId);
                    Navigator.pop(ctx);
                  },
                  child: const Text('ليست احتيالاً'),
                ),
              ),
            ],
          ]),
        ]),
      ),
    ],
  );
}
