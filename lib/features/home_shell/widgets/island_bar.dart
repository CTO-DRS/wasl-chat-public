import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/common.dart';
import 'package:wasl_chat/shared/widgets/wasl_popup.dart';

/// اختصارات تبويب يسجلها كل قسم (إنشاء دائرة، قناة…) ليعرضها الضغط المطوّل
class IslandShortcuts {
  IslandShortcuts._();

  /// tab -> (عنوان، أيقونة، فعل)
  static final Map<int, List<IslandShortcut>> byTab = {};

  /// فتح الأوامر الصوتية (ضغطة مطوّلة على زر «ابدأ»)
  static VoidCallback? voice;

  static void register(int tab, List<IslandShortcut> items) => byTab[tab] = items;
  static void unregister(int tab) => byTab.remove(tab);
}

class IslandShortcut {
  const IslandShortcut(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

class IslandTab {
  const IslandTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge,
  });
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// عدّاد حي على الأيقونة (غير المقروء)
  final ValueListenable<int>? badge;
}

/// «الجزيرة» (2026-12): شريط سفلي عائم بأربعة أقسام. التبويب النشط يتمدد
/// باسمه والباقي أيقونات، ويصغر مع التمرير لأسفل ويعود مع الصعود،
/// والضغط المطوّل على أي قسم يفتح اختصاراته من موضع الإصبع.
class IslandBar extends StatelessWidget {
  const IslandBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    required this.compact,
    required this.accent,
    this.radius = 30,
  });

  final List<IslandTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final bool compact;
  final Color accent;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 52.0 : 64.0;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(compact ? 56 : WaslSpace.lg, 0, compact ? 56 : WaslSpace.lg, WaslSpace.md),
        child: AnimatedContainer(
          key: const ValueKey('island-bar'),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          height: h,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                decoration: BoxDecoration(
                  color: context.surfaceAlt.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: context.hairline, width: 0.7),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      flex: i == index && !compact ? 5 : 3,
                      child: _Item(
                        tab: tabs[i],
                        selected: i == index,
                        compact: compact,
                        accent: accent,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(i);
                        },
                        onLongPress: () => _shortcuts(context, i),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _shortcuts(BuildContext context, int i) {
    final items = IslandShortcuts.byTab[i];
    if (items == null || items.isEmpty) return;
    HapticFeedback.mediumImpact();
    showWaslPopup<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(tabs[i].label, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('اختصارات', style: TextStyle(color: ctx.textTertiary)),
          ),
          for (final s in items)
            ListTile(
              leading: Icon(s.icon, color: accent),
              title: Text(s.label),
              onTap: () {
                Navigator.pop(ctx);
                s.onTap();
              },
            ),
        ]),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.tab,
    required this.selected,
    required this.compact,
    required this.accent,
    required this.onTap,
    required this.onLongPress,
  });
  final IslandTab tab;
  final bool selected;
  final bool compact;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? accent : context.textTertiary;
    Widget icon = Icon(selected ? tab.selectedIcon : tab.icon, size: 24, color: fg);
    final b = tab.badge;
    if (b != null) {
      icon = ValueListenableBuilder<int>(
        valueListenable: b,
        builder: (context, n, child) => n <= 0
            ? child!
            : Stack(clipBehavior: Clip.none, children: [
                child!,
                PositionedDirectional(top: -7, start: -12, child: UnreadBadge(n)),
              ]),
        child: icon,
      );
    }
    final showLabel = selected && !compact;
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      child: Tooltip(
        message: '${tab.label} · اضغط مطوّلاً للاختصارات',
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: showLabel ? 14 : 10, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? accent.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                icon,
                if (showLabel) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: WaslFont.meta)),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
