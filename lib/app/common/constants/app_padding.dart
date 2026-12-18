import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

enum AppPadding {
  none(0),
  xxSmall(AppSizes.xxSmall),
  xSmall(AppSizes.xSmall),
  small(AppSizes.small),
  medium(AppSizes.medium),
  large(AppSizes.large),
  xLarge(AppSizes.xLarge),
  xxLarge(AppSizes.xxLarge),
  huge(AppSizes.huge);

  AppPadding(this.value);

  final double value;

  EdgeInsets get all => EdgeInsets.all(value);

  EdgeInsets get horizontal => EdgeInsets.symmetric(horizontal: value);

  EdgeInsets get vertical => EdgeInsets.symmetric(vertical: value);
}
