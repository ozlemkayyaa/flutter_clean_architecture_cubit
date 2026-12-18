import 'package:app_architecture/app/common/enums/app_error_code_enum.dart';
import 'package:app_architecture/app/common/widgets/empty_state/app_empty_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/l10n.dart';

void main() {
  Future<void> pumpError(WidgetTester tester, AppErrorCode error) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppEmptyState.error(l10n: l10n, error: error, onRetry: () {}),
          ),
        ),
      );

  group('AppEmptyState.error', () {
    testWidgets('shows the mapped message under the title', (tester) async {
      await pumpError(tester, AppErrorCode.network);

      expect(find.text(l10n.unknownError), findsOneWidget);
      expect(find.text(l10n.noInternetConnection), findsOneWidget);
      expect(find.text(l10n.retry), findsOneWidget);
    });

    testWidgets('does not repeat a message that equals the title', (
      tester,
    ) async {
      await pumpError(tester, AppErrorCode.unknown);

      expect(find.text(l10n.unknownError), findsOneWidget);
    });
  });
}
