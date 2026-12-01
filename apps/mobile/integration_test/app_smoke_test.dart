import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

/// Device smoke test on the emulator. Grant notification access first with
/// `tool/grant_listener.sh`, then:
///
///   patrol test -t integration_test/app_smoke_test.dart \
///     --flavor dev --dart-define-from-file=env/local.json
const _timeout = Duration(seconds: 30);

void main() {
  patrolTest('E2E smoke: the dev app starts on Home with tracking on', (
    $,
  ) async {
    // The first-run screens (onboarding, Payment apps) have their own widget
    // tests; here they are marked done.
    final prefs = SharedPreferencesAsync();
    await prefs.setBool(OnboardingKeys.done, true);
    await prefs.setStringList(PaymentApps.allowlistKey, [
      'com.maybank2u.life',
      'my.com.tngdigital.ewallet',
      'com.grabtaxi.passenger',
      'com.google.android.apps.walletnfcrel',
    ]);
    await prefs.setBool(PaymentApps.chosenKey, true);

    await app.main();
    await $(const Key('nav-bar')).waitUntilVisible(timeout: _timeout);
    await $(const Key('tracking-pill')).waitUntilVisible(timeout: _timeout);
    expect($('Tracking payments').exists, isTrue);
  });
}
