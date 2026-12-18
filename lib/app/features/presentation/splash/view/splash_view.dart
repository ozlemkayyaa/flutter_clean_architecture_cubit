import 'dart:async';

import 'package:app_architecture/app/common/get_it/service_locator.dart';
import 'package:app_architecture/app/common/widgets/scaffold/app_scaffold.dart';
import 'package:app_architecture/app/features/presentation/splash/cubit/splash_cubit.dart';
import 'package:app_architecture/app/features/presentation/splash/mixin/splash_view_mixin.dart';
import 'package:app_architecture/app/features/presentation/splash/widgets/splash_intro.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class SplashView extends StatelessWidget with SplashViewMixin {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SplashCubit>(
      create: (_) {
        final cubit = getIt<SplashCubit>();
        unawaited(cubit.init());
        return cubit;
      },
      child: BlocListener<SplashCubit, SplashState>(
        listenWhen: (previous, current) =>
            !previous.isCompleted && current.isCompleted,
        listener: (context, _) => onSplashCompleted(context),
        child: AppScaffold(
          hasAppBar: false,
          body: BlocSelector<SplashCubit, SplashState, bool>(
            selector: (state) => state.isWaiting,
            builder: (context, isWaiting) => SplashIntro(
              isWaiting: isWaiting,
              onFinished: context.read<SplashCubit>().finishIntro,
            ),
          ),
        ),
      ),
    );
  }
}
