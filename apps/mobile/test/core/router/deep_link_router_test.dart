import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';

import '../../support/harness.dart';

/// The go_router top-level redirect maps a bolui:// URI (as Flutter passes it
/// from the Android intent) to the app route.
void main() {
  appTest('bolui://group/<id> lands on /groups/<id>', (tester, app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    router.go('bolui://group/g-1');
    await tester.pump();
    await tester.pump();
    expect(router.state.uri.toString(), '/groups/g-1');
  });

  appTest('bolui://post/<id> lands on /posts/<id>', (tester, app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    router.go('bolui://post/p-1');
    await tester.pump();
    await tester.pump();
    expect(router.state.uri.toString(), '/posts/p-1');
  });

  appTest('an unknown bolui:// host lands on Home', (tester, app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    final router = await app.pumpRouter(tester, location: '/activity');
    await tester.pumpAndSettle();
    router.go('bolui://wallet/1');
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/home');
  });
}
