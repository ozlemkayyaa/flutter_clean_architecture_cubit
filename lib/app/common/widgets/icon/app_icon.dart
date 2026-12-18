import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:material_ui/material_ui.dart';

/// Draws a generated SVG icon the way [Icon] draws a glyph: size and color
/// come from the surrounding [IconTheme] (IconButton, ListTile,
/// SegmentedButton) unless given.
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size, this.color});

  final SvgGenImage icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final size = this.size ?? iconTheme.size;
    final color = this.color ?? iconTheme.color;
    return icon.svg(
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
