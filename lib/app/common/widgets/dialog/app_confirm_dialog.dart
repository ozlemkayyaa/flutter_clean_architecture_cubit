import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';

class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.message,
  });

  final String title;
  final String confirmLabel;
  final String? message;

  /// `true` only when the user pressed the confirm button.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    String? message,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: title,
        confirmLabel: confirmLabel,
        message: message,
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: switch (message) {
        final message? => Text(message),
        null => null,
      },
      actions: [
        TextButton(
          onPressed: () => context.router.maybePop(false),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => context.router.maybePop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
