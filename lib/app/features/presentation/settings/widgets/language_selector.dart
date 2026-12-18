import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:material_ui/material_ui.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Locale? selected;
  final ValueChanged<Locale?> onSelected;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<Locale?>(
      groupValue: selected,
      onChanged: onSelected,
      child: Column(
        children: [
          RadioListTile<Locale?>(
            value: null,
            title: Text(context.l10n.languageSystem),
          ),
          for (final locale in AppLocalizations.supportedLocales)
            RadioListTile<Locale?>(
              value: locale,
              title: Text(lookupAppLocalizations(locale).languageName),
            ),
        ],
      ),
    );
  }
}
