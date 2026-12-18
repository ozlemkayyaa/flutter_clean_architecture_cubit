import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/core/extensions/context_extensions.dart';
import 'package:app_architecture/core/extensions/widgets/padding_extensions.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';

class CachedDataNotice extends StatelessWidget {
  const CachedDataNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          AppIcon(
            Assets.icons.clock,
            size: AppSizes.large,
            color: context.colorScheme.onSurfaceVariant,
          ),
          const Gap(AppSizes.small),
          Expanded(
            child: Text(
              context.l10n.showingCachedData,
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ).symmetricPadding(horizontal: AppSizes.large, vertical: AppSizes.small),
    );
  }
}
