import 'package:material_ui/material_ui.dart';

/// ألوان المحتوى فوق فقاعتي — مشتقة من تباين لون الفقاعة المختار
class OwnInk {
  const OwnInk({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.readTick,
    required this.quoteFill,
  });
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color readTick;
  final Color quoteFill;
}
