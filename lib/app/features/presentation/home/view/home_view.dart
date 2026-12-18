import 'dart:async';

import 'package:app_architecture/app/common/gen/assets.gen.dart';
import 'package:app_architecture/app/common/get_it/service_locator.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/widgets/empty_state/app_empty_state.dart';
import 'package:app_architecture/app/common/widgets/icon/app_icon.dart';
import 'package:app_architecture/app/common/widgets/loader/app_loader.dart';
import 'package:app_architecture/app/common/widgets/scaffold/app_scaffold.dart';
import 'package:app_architecture/app/features/presentation/home/cubit/home_cubit.dart';
import 'package:app_architecture/app/features/presentation/home/mixin/home_view_mixin.dart';
import 'package:app_architecture/app/features/presentation/home/widgets/cached_data_notice.dart';
import 'package:app_architecture/app/features/presentation/home/widgets/example_list.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class HomeView extends StatelessWidget with HomeViewMixin {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HomeCubit>(
      create: (_) {
        final cubit = getIt<HomeCubit>();
        unawaited(cubit.load());
        return cubit;
      },
      child: AppScaffold(
        title: context.l10n.homeTitle,
        applyBodyPadding: false,
        actions: [
          IconButton(
            tooltip: context.l10n.settingsTitle,
            icon: AppIcon(Assets.icons.settings),
            onPressed: () => openSettings(context),
          ),
        ],
        body: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state.isLoading) return const AppLoader();
            if (state.error case final error?) {
              return AppEmptyState.error(
                l10n: context.l10n,
                error: error,
                onRetry: context.read<HomeCubit>().getExamples,
              );
            }
            return Column(
              children: [
                if (state.isShowingCachedData) const CachedDataNotice(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: context.read<HomeCubit>().getExamples,
                    child: ExampleList(
                      examples: state.examples,
                      onDelete: (example) => confirmDelete(context, example),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
