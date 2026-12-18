import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/common/gen/app_localizations.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/core/extensions/context_extensions.dart';
import 'package:app_architecture/core/extensions/widgets/padding_extensions.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  factory AppEmptyState.error({
    required AppLocalizations l10n,
    required AppErrorCode error,
    required VoidCallback onRetry,
  }) {
    final message = error.message(l10n);
    return AppEmptyState(
      icon: Assets.icons.alertCircle,
      title: l10n.unknownError,
      subtitle: message == l10n.unknownError ? null : message,
      action: TextButton(onPressed: onRetry, child: Text(l10n.retry)),
    );
  }

  final SvgGenImage icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final action = this.action;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: AppSizes.huge,
            backgroundColor: context.colorScheme.surfaceContainerHighest,
            child: AppIcon(
              icon,
              size: AppSizes.xxLarge,
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const Gap(AppSizes.medium),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.textTheme.titleMedium,
          ),
          if (subtitle != null) ...[
            const Gap(AppSizes.xSmall),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (action != null) ...[const Gap(AppSizes.medium), action],
        ],
      ).symmetricPadding(horizontal: AppSizes.xxLarge),
    );
  }
}
