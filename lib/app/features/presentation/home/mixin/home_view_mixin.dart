import 'dart:async';

import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/common/l10n/l10n_extension.dart';
import 'package:app_architecture/app/common/router/app_router.gr.dart';
import 'package:app_architecture/app/common/widgets/dialog/app_confirm_dialog.dart';
import 'package:app_architecture/app/common/widgets/snackbar/app_snack_bar.dart';
import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:app_architecture/app/features/presentation/blocking_loader/cubit/blocking_loader_cubit.dart';
import 'package:app_architecture/app/features/presentation/home/cubit/home_cubit.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

mixin HomeViewMixin {
  void openSettings(BuildContext context) =>
      unawaited(context.router.push(const SettingsRoute()));

  Future<bool> confirmDelete(BuildContext context, ExampleModel example) async {
    final cubit = context.read<HomeCubit>();
    final loader = context.read<BlockingLoaderCubit>();
    final l10n = context.l10n;
    final confirmed = await AppConfirmDialog.show(
      context,
      title: l10n.deleteConfirmTitle,
      confirmLabel: l10n.delete,
      message: example.title,
    );
    if (!confirmed) return false;
    final error = await loader.run(() => cubit.deleteExample(example));
    if (error != null) AppSnackBar.warning(message: error.message(l10n));
    return error == null;
  }
}
