import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/app/features/presentation/no_network/cubit/no_network_cubit.dart';
import 'package:app_architecture/core/extensions/context_extensions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Sits above the navigator and is drawn from the cubit's state, not from its
/// changes: an app that is already offline before its first frame, or that has
/// no `Scaffold` on screen yet, shows the banner too. Its `SafeArea` takes the
/// status bar inset over from the screen in one step and only the row below it
/// slides, so the screen moves once instead of jumping.
class NoNetworkBanner extends StatelessWidget {
  const NoNetworkBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<NoNetworkCubit, NoNetworkState, bool>(
      selector: (state) => state.isOnline,
      builder: (context, isOnline) {
        return TweenAnimationBuilder<double>(
          tween: Tween(end: isOnline ? 0 : 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : kThemeAnimationDuration,
          curve: Curves.easeOut,
          builder: (context, visible, _) {
            final isVisible = visible > 0;
            return Column(
              children: [
                if (isVisible)
                  ColoredBox(
                    color:
                        MaterialBannerTheme.of(context).backgroundColor ??
                        context.colorScheme.surfaceContainerHighest,
                    child: SafeArea(
                      bottom: false,
                      child: ClipRect(
                        child: Align(
                          alignment: AlignmentDirectional.bottomCenter,
                          heightFactor: visible,
                          child: MaterialBanner(
                            leading: AppIcon(Assets.icons.wifiOff),
                            content: Text(context.l10n.noInternetConnection),
                            actions: [
                              TextButton(
                                onPressed: context
                                    .read<NoNetworkCubit>()
                                    .checkConnection,
                                child: Text(context.l10n.retry),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: isVisible,
                    child: child,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
