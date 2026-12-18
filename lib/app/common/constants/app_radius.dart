import 'package:material_ui/material_ui.dart';

enum AppRadius {
  xSmall(4),
  small(8),
  medium(12),
  large(16),
  xLarge(24),
  pill(100);

  AppRadius(this.value);

  final double value;

  Radius get radius => Radius.circular(value);

  BorderRadius get circular => BorderRadius.circular(value);

  BorderRadius get top => BorderRadius.vertical(top: radius);

  BorderRadius get bottom => BorderRadius.vertical(bottom: radius);
}
