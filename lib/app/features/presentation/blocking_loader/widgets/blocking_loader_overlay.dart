import 'package:app_architecture/app/common/constants/app_colors.dart';
import 'package:app_architecture/app/common/widgets/loader/app_loader.dart';
import 'package:app_architecture/app/features/presentation/blocking_loader/cubit/blocking_loader_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Sits above the navigator: while a user-initiated request runs, the barrier
/// swallows touches (and with them the iOS back swipe). Android back is
/// handled by the router: `BlockingBackButtonDispatcher` for the button,
/// `BlockingPopObserver` for the gesture.
class BlockingLoaderOverlay extends StatelessWidget {
  const BlockingLoaderOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        BlocSelector<BlockingLoaderCubit, BlockingLoaderState, bool>(
          selector: (state) => state.isBlocking,
          builder: (context, isBlocking) {
            if (!isBlocking) return const SizedBox.shrink();
            return const Stack(
              children: [
                ModalBarrier(dismissible: false, color: AppColors.black26),
                AppLoader(),
              ],
            );
          },
        ),
      ],
    );
  }
}
