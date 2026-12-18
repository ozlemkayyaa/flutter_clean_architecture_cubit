import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/core/extensions/context_extensions.dart';
import 'package:app_architecture/core/extensions/widgets/padding_extensions.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class ExampleListTile extends StatelessWidget {
  const ExampleListTile({
    super.key,
    required this.example,
    required this.onDelete,
  });

  final ExampleModel example;
  final AsyncValueGetter<bool> onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('dismissible_example_${example.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => onDelete(),
      background: ColoredBox(
        color: context.colorScheme.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppIcon(
            Assets.icons.delete,
            color: context.colorScheme.onErrorContainer,
          ).symmetricPadding(horizontal: AppSizes.large),
        ),
      ),
      child: ListTile(
        title: Text(example.title ?? '', style: context.textTheme.bodyLarge),
      ),
    );
  }
}
