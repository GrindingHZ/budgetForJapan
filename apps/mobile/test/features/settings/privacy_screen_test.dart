import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/settings/presentation/screens/privacy_screen.dart';

import '../../support/harness.dart';

void main() {
  appTest(
    'BR-PRV-06 the Privacy notice names PDPA, what is uploaded, what stays and deletion',
    (tester, app) async {
      await app.pump(tester, const PrivacyScreen());
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Personal Data Protection Act'),
        findsOneWidget,
      );
      // BR-PRV-01: what is uploaded.
      expect(
        find.text('Saved payments, including the bank notification text'),
        findsOneWidget,
      );
      // BR-PRV-02: what stays on the phone.
      await tester.scrollUntilVisible(
        find.byKey(const Key('privacy-stays')),
        200,
      );
      expect(
        find.textContaining(
          'Waiting payments, the notification log and dropped notifications stay on this phone.',
        ),
        findsOneWidget,
      );
      // BR-AIX-02: the AI reading and the [ME] masking are named.
      await tester.scrollUntilVisible(
        find.textContaining('replaced with [ME]'),
        200,
      );
      expect(find.textContaining('ILMU'), findsWidgets);
      expect(find.textContaining('Anthropic'), findsWidgets);
      // BR-ACC-08: the delete account pointer.
      await tester.scrollUntilVisible(
        find.byKey(const Key('privacy-open-account')),
        200,
      );
      expect(find.textContaining('Delete account'), findsOneWidget);
    },
  );

  appTest('Settings → Privacy notice opens from Me', (tester, app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    await app.pumpRouter(tester, location: '/me');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('me-settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Privacy notice'), 200);
    await tester.tap(find.text('Privacy notice'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsOneWidget);
  });
}
