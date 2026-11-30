import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/platform/listener_control.dart';
import 'package:bolui/features/settings/presentation/screens/troubleshooting_screen.dart';

import '../../support/harness.dart';

void main() {
  appTest(
    'Troubleshooting: access, Force-stop text (TC-BG-05), restart and the tester',
    (tester, app) async {
      app.listener.xiaomi = true;
      app.listener.reconnectResult = ReconnectResult.throttled;
      await app.pump(tester, const TroubleshootingScreen());
      await tester.pumpAndSettle();
      expect(find.text('On'), findsOneWidget);
      expect(find.text("Don't Force stop BoLui"), findsOneWidget);
      expect(
        find.textContaining(
          'Android stops payment tracking until you open BoLui again',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('ts-xiaomi')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ts-restart')));
      await tester.pumpAndSettle();
      expect(find.textContaining('tried a moment ago'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('ts-sample')),
        'You have SPENT RM 5.00 AT KEDAI. View details',
      );
      await tester.ensureVisible(find.byKey(const Key('ts-test')));
      await tester.tap(find.byKey(const Key('ts-test')));
      await tester.pumpAndSettle();
      final result = tester.widget<Text>(find.byKey(const Key('ts-result')));
      expect(result.data, 'Spent · RM 5.00 · KEDAI · Generic rule');
    },
    size: const Size(411, 2600),
  );
}
