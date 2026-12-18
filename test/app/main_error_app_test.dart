import 'package:app_architecture/app/main_error_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/l10n.dart';

void main() {
  testWidgets('the start-up error fills the screen and shows the copy', (
    tester,
  ) async {
    await tester.pumpWidget(const MainErrorApp());

    expect(find.text(l10n.startupError), findsOneWidget);
    expect(
      tester.getSize(find.byType(Scaffold)),
      tester.view.physicalSize / tester.view.devicePixelRatio,
    );
  });
}
