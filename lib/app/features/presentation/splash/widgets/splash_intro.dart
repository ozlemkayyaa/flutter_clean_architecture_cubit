import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/core/extensions/context_extensions.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';

class SplashIntro extends StatelessWidget {
  const SplashIntro({
    super.key,
    required this.isWaiting,
    required this.onFinished,
  });

  final bool isWaiting;
  final VoidCallback onFinished;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : Durations.extralong4,
            curve: Curves.easeOut,
            onEnd: onFinished,
            builder: (context, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Assets.images.appLogo.image(
                  width: AppSizes.xxxHuge,
                  height: AppSizes.xxxHuge,
                  excludeFromSemantics: true,
                ),
                const Gap(AppSizes.large),
                Text(context.l10n.appName, style: context.textTheme.titleLarge),
              ],
            ),
          ),
          const Gap(AppSizes.xxLarge),
          Opacity(
            opacity: isWaiting ? 1 : 0,
            child: const CircularProgressIndicator(),
          ),
        ],
      ),
    );
  }
}
