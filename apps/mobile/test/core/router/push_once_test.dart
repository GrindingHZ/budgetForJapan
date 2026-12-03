import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/router/push_once.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/check_payments/presentation/screens/check_payments_screen.dart';
import 'package:bolui/features/feed/presentation/screens/post_detail_screen.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';

import '../../support/harness.dart';
import '../../support/seed.dart';

void main() {
  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  appTest('two taps on the island\'s payments to check before the next frame '
      'open Check payments once', (tester, app) async {
    await existingUser(app);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await seedCard(app.db, 'c1');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-status')));
    await tester.tap(find.byKey(const Key('nav-status')));
    await tester.pumpAndSettle();

    expect(
      find.byType(CheckPaymentsScreen, skipOffstage: false),
      findsOneWidget,
    );
  });

  appTest('the same notification route opened twice stacks one page', (
    tester,
    app,
  ) async {
    await existingUser(app);
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();

    router.pushOnce('/posts/p1');
    await tester.pumpAndSettle();
    expect(router.pushOnce('/posts/p1'), isNull);
    await tester.pumpAndSettle();

    expect(find.byType(PostDetailScreen, skipOffstage: false), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/home');
  });
}
