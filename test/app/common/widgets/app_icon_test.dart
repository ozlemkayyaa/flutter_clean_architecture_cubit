import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<SvgPicture> pumpIcon(WidgetTester tester, AppIcon icon) async {
    await tester.pumpWidget(
      IconTheme(
        data: const IconThemeData(size: 18, color: AppColors.red),
        child: icon,
      ),
    );
    return tester.widget<SvgPicture>(find.byType(SvgPicture));
  }

  testWidgets('takes size and color from the IconTheme', (tester) async {
    final picture = await pumpIcon(tester, AppIcon(Assets.icons.settings));

    expect(picture.width, 18);
    expect(picture.height, 18);
    expect(
      picture.colorFilter,
      const ColorFilter.mode(AppColors.red, BlendMode.srcIn),
    );
  });

  testWidgets('a given size and color win over the IconTheme', (tester) async {
    final picture = await pumpIcon(
      tester,
      AppIcon(Assets.icons.settings, size: 32, color: AppColors.green),
    );

    expect(picture.width, 32);
    expect(
      picture.colorFilter,
      const ColorFilter.mode(AppColors.green, BlendMode.srcIn),
    );
  });
}
