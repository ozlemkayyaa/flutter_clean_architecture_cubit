import 'package:app_architecture/app/common/constants/app_padding.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/app/features/data/enums/app_theme_mode_enum.dart';
import 'package:material_ui/material_ui.dart';

class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final AppThemeMode selected;
  final ValueChanged<AppThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<AppThemeMode>(
      expandedInsets: AppPadding.large.horizontal,
      showSelectedIcon: false,
      segments: [
        for (final mode in AppThemeMode.values)
          ButtonSegment(
            value: mode,
            icon: AppIcon(mode.icon),
            label: Text(mode.label(context.l10n)),
          ),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onSelected(selection.first),
    );
  }
}
