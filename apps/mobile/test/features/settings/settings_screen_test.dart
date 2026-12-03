import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/settings/presentation/providers/developer_options_provider.dart';
import 'package:bolui/features/settings/presentation/screens/developer_options_screen.dart';
import 'package:bolui/features/settings/presentation/screens/me_screen.dart';
import 'package:bolui/features/settings/presentation/screens/settings_screen.dart';

import '../../support/fake_auth.dart';
import '../../support/harness.dart';

const _technical = [
  'Sync status',
  'Notification log',
  'Troubleshooting',
  'Check for updates',
  'Developer options',
];

void main() {
  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  appTest('Me shows the person, Insights and one way into Settings', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await app.pumpRouter(tester, location: '/me');
    await tester.pumpAndSettle();
    expect(find.text('Not signed in'), findsOneWidget);
    expect(find.byKey(const Key('me-sign-in')), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.byKey(const Key('me-settings')), findsOneWidget);
    // One way in: no gear next to the Settings row.
    expect(find.byKey(const Key('me-settings-action')), findsNothing);
    expect(find.byKey(const Key('me-stat-payments')), findsOneWidget);
    expect(find.text('Payment apps'), findsNothing);
    for (final t in _technical) {
      expect(find.text(t), findsNothing);
    }
    await tester.ensureVisible(find.byKey(const Key('me-settings')));
    await tester.tap(find.byKey(const Key('me-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-payments')), findsOneWidget);
  });

  appTest('Me shows the signed-in name and username', (tester, app) async {
    await app.pump(
      tester,
      const MeScreen(),
      extra: [
        signedInProfileProvider.overrideWithValue(
          AsyncData(testMe(username: 'meiling', needsConsent: false)),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('Mei Ling'), findsOneWidget);
    expect(find.text('@meiling'), findsOneWidget);
    expect(find.byKey(const Key('me-sign-in')), findsNothing);
  });

  appTest('Settings groups its rows and hides the technical ones', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await app.pumpRouter(tester, location: '/settings');
    await tester.pumpAndSettle();
    for (final t in [
      'Payments',
      'Payment apps',
      'My accounts',
      'Categories and buckets',
      'Account and privacy',
      'Account',
      'Notifications',
      'Privacy notice',
      'About',
      'About BoLui',
      'Licences',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    for (final t in _technical) {
      expect(find.text(t), findsNothing, reason: t);
    }
    expect(find.byKey(const Key('settings-tracking-off')), findsNothing);
  });

  appTest('Settings warns in Payments only when tracking has stopped', (
    tester,
    app,
  ) async {
    await existingUser(app);
    app.listener.connected = false;
    await app.pumpRouter(tester, location: '/settings');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-tracking-off')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-tracking-off')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ts-access')), findsOneWidget);
  });

  appTest('7 taps on the version in About turn on Developer options', (
    tester,
    app,
  ) async {
    await existingUser(app);
    final router = await app.pumpRouter(tester, location: '/settings');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-about-app')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const Key('about-version')));
    }
    await tester.pumpAndSettle();
    expect(find.text('Developer options on'), findsNothing);
    await tester.tap(find.byKey(const Key('about-version')));
    await tester.pumpAndSettle();
    expect(find.text('Developer options on'), findsOneWidget);
    expect(await app.prefs.getBool(DeveloperOptionsKeys.on), isTrue);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-developer-options')));
    await tester.pumpAndSettle();
    expect(find.byType(DeveloperOptionsScreen), findsOneWidget);
    for (final t in [
      'Sync status',
      'Notification log',
      'Troubleshooting',
      'Check for updates',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }

    await tester.tap(find.byKey(const Key('dev-options-switch')));
    await tester.pumpAndSettle();
    expect(find.byType(DeveloperOptionsScreen), findsNothing);
    expect(find.byKey(const Key('settings-developer-options')), findsNothing);
    expect(await app.prefs.getBool(DeveloperOptionsKeys.on), isFalse);
  });

  appTest('Settings ends with Sign out, the version and the user id', (
    tester,
    app,
  ) async {
    var signOuts = 0;
    await app.pump(
      tester,
      const SettingsScreen(),
      extra: [
        signedInProfileProvider.overrideWithValue(
          AsyncData(testMe(username: 'meiling', needsConsent: false)),
        ),
        signOutProvider.overrideWithValue(() async => signOuts++),
      ],
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-footer')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('User ID user-1'), findsOneWidget);
    expect(find.textContaining('BoLui '), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of BoLui?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('account-sign-out-confirm')));
    await tester.pumpAndSettle();
    expect(signOuts, 1);
  });

  appTest('signed out, Settings shows no Sign out or user id', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await app.pumpRouter(tester, location: '/settings');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-footer')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('settings-sign-out')), findsNothing);
    expect(find.textContaining('User ID'), findsNothing);
  });
}
