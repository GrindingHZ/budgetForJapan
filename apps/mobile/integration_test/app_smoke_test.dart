import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

/// Device smoke test (spec 17.1, Patrol on the emulator). It needs the local
/// stack with the seed (`make up && make seed`) and notification access
/// granted with `tool/grant_listener.sh` (docs/runbooks/e2e-emulator.md):
///
///   patrol test -t integration_test/app_smoke_test.dart \
///     --flavor dev --dart-define-from-file=env/local.json
///
/// BOLUI_E2E_USER picks the seeded persona (default meiling).
const _user = String.fromEnvironment('BOLUI_E2E_USER', defaultValue: 'meiling');

const _timeout = Duration(seconds: 30);

void main() {
  patrolTest(
    'E2E smoke: the dev app starts on Home, signs in as a seeded user and '
    'shows Home with tracking on',
    ($) async {
      // Skip the first-run screens (onboarding, Payment apps): they have
      // their own widget tests. Notification access comes from adb.
      final prefs = SharedPreferencesAsync();
      await prefs.setBool(OnboardingKeys.done, true);
      await prefs.setStringList(PaymentApps.allowlistKey, [
        'com.maybank2u.life',
        'my.com.tngdigital.ewallet',
        'com.grabtaxi.passenger',
        'com.google.android.apps.walletnfcrel',
        'dev.fakebank.generic',
      ]);
      await prefs.setBool(PaymentApps.chosenKey, true);

      await app.main();
      await $(const Key('nav-bar')).waitUntilVisible(timeout: _timeout);
      await $(const Key('tracking-pill')).waitUntilVisible(timeout: _timeout);

      // Me → Account → Sign in → Sign in as a seeded user.
      await $(const Key('nav-bar')).$('Me').tap();
      await $('Account').tap();
      await $(const Key('account-sign-in')).tap();
      await $(Key('dev-user-$_user')).scrollTo().tap();

      // BR-PRV-01: the upload notice when the account has no consent yet.
      final agree = $(const Key('consent-agree'));
      try {
        await agree.waitUntilVisible(timeout: const Duration(seconds: 5));
        await agree.tap();
      } on WaitUntilVisibleTimeoutException {
        // The persona agreed already.
      }

      await $(
        const Key('account-username'),
      ).waitUntilVisible(timeout: _timeout);
      expect(find.textContaining(_user), findsWidgets);

      // Home with tracking on (tool/grant_listener.sh) and the latest payments
      // restored through sync pull (TR-SEED-01).
      await $.tester.pageBack();
      await $(const Key('nav-bar')).$('Home').tap();
      await $(const Key('tracking-pill')).waitUntilVisible(timeout: _timeout);
      expect($('Tracking payments').exists, isTrue);
      await $('Latest payments').waitUntilVisible(timeout: _timeout);
    },
  );
}
