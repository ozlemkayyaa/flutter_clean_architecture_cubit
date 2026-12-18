import 'package:app_architecture/app/common/constants/app_sizes.dart';
import 'package:app_architecture/core/extensions/widgets/padding_extensions.dart';
import 'package:material_ui/material_ui.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.appBar,
    this.hasAppBar = true,
    this.applyBodyPadding = true,
    this.applyTopSafeArea = true,
    this.applyBottomSafeArea = false,
    this.backgroundColor,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? appBar;
  final bool hasAppBar;
  final bool applyBodyPadding;
  final bool applyTopSafeArea;
  final bool applyBottomSafeArea;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final applyTop = !hasAppBar && applyTopSafeArea;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: hasAppBar
            ? appBar ??
                  AppBar(
                    title: title == null ? null : Text(title),
                    actions: actions,
                  )
            : null,
        body: SafeArea(
          top: applyTop,
          bottom: applyBottomSafeArea,
          child: applyBodyPadding
              ? body.symmetricPadding(horizontal: AppSizes.large)
              : body,
        ),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      ),
    );
  }
}
