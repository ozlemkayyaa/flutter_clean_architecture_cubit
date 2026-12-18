import 'dart:async';

import 'package:app_architecture/app/common/router/app_router.gr.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

mixin SplashViewMixin {
  // The only place that builds the first stack. With a sign-in flow, branch
  // here: no session → [AuthRoute()], session → [HomeRoute()].
  void onSplashCompleted(BuildContext context) =>
      unawaited(context.router.replaceAll([const HomeRoute()]));
}
