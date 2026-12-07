import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';

// One test for each case of `OnboardingRulesTest.kt` of 0.1.1.
void main() {
  test('a new user sees onboarding', () {
    expect(
      OnboardingRules.shouldShow(
        done: false,
        accessGranted: false,
        paymentAppsChosen: false,
      ),
      true,
    );
  });

  test('an existing user with access does not see onboarding', () {
    expect(
      OnboardingRules.shouldShow(
        done: false,
        accessGranted: true,
        paymentAppsChosen: true,
      ),
      false,
    );
  });

  test('a user who chose the apps before does not see onboarding', () {
    expect(
      OnboardingRules.shouldShow(
        done: false,
        accessGranted: false,
        paymentAppsChosen: true,
      ),
      false,
    );
  });

  test('a user with the done flag does not see onboarding', () {
    expect(
      OnboardingRules.shouldShow(
        done: true,
        accessGranted: false,
        paymentAppsChosen: false,
      ),
      false,
    );
  });

  test('Android 13 after the settings shows the blocked help', () {
    expect(
      OnboardingRules.blockedHelp(
        33,
        openedSettings: true,
        accessGranted: false,
      ),
      true,
    );
  });

  test('Android 12 does not show the blocked help', () {
    expect(
      OnboardingRules.blockedHelp(
        32,
        openedSettings: true,
        accessGranted: false,
      ),
      false,
    );
  });

  test('the blocked help does not show before the settings open', () {
    expect(
      OnboardingRules.blockedHelp(
        35,
        openedSettings: false,
        accessGranted: false,
      ),
      false,
    );
  });

  test('access after the settings goes to the payment apps step', () {
    expect(
      OnboardingRules.afterSettings(
        OnboardingStep.access,
        35,
        accessGranted: true,
      ),
      OnboardingStep.apps,
    );
  });

  test(
    'no access after the settings on Android 14 goes to the blocked help',
    () {
      expect(
        OnboardingRules.afterSettings(
          OnboardingStep.access,
          34,
          accessGranted: false,
        ),
        OnboardingStep.blocked,
      );
    },
  );

  test('no access after the settings on Android 12 stays on access', () {
    expect(
      OnboardingRules.afterSettings(
        OnboardingStep.access,
        31,
        accessGranted: false,
      ),
      OnboardingStep.access,
    );
  });

  test('access after the blocked help goes to the payment apps step', () {
    expect(
      OnboardingRules.afterSettings(
        OnboardingStep.blocked,
        34,
        accessGranted: true,
      ),
      OnboardingStep.apps,
    );
  });

  test('the settings do not change the running step', () {
    expect(
      OnboardingRules.afterSettings(
        OnboardingStep.running,
        34,
        accessGranted: true,
      ),
      OnboardingStep.running,
    );
  });

  test(
    'a resume with access on the blocked help goes to the payment apps step',
    () {
      expect(
        OnboardingRules.onResume(
          OnboardingStep.blocked,
          34,
          accessGranted: true,
          openedSettings: false,
        ),
        OnboardingStep.apps,
      );
    },
  );

  test(
    'a resume with access on the access step goes to the payment apps step',
    () {
      expect(
        OnboardingRules.onResume(
          OnboardingStep.access,
          34,
          accessGranted: true,
          openedSettings: false,
        ),
        OnboardingStep.apps,
      );
    },
  );

  test('a resume without access and without the settings stays on access', () {
    expect(
      OnboardingRules.onResume(
        OnboardingStep.access,
        34,
        accessGranted: false,
        openedSettings: false,
      ),
      OnboardingStep.access,
    );
  });

  test(
    'a resume without access after the settings on Android 14 goes to the blocked help',
    () {
      expect(
        OnboardingRules.onResume(
          OnboardingStep.access,
          34,
          accessGranted: false,
          openedSettings: true,
        ),
        OnboardingStep.blocked,
      );
    },
  );

  test('a resume does not change the running step', () {
    expect(
      OnboardingRules.onResume(
        OnboardingStep.running,
        34,
        accessGranted: true,
        openedSettings: true,
      ),
      OnboardingStep.running,
    );
  });

  test('the blocked help has the step number of access', () {
    expect(OnboardingRules.stepNumber(OnboardingStep.blocked), 1);
  });

  test('the welcome and ready steps have no step number', () {
    expect(OnboardingRules.stepNumber(OnboardingStep.welcome), null);
    expect(OnboardingRules.stepNumber(OnboardingStep.ready), null);
    expect(OnboardingRules.stepNumber(OnboardingStep.running), 3);
  });

  group('auto-open (BR-CHK-07, Koban AutoOpen)', () {
    test('a new user gets onboarding first', () {
      expect(
        autoOpenTarget(
          onboardingDone: false,
          accessGranted: false,
          paymentAppsChosen: false,
          waiting: 3,
        ),
        AutoOpenTarget.onboarding,
      );
    });

    test('access without a saved app choice opens Payment apps', () {
      expect(
        autoOpenTarget(
          onboardingDone: true,
          accessGranted: true,
          paymentAppsChosen: false,
          waiting: 3,
        ),
        AutoOpenTarget.paymentApps,
      );
    });

    test('waiting cards open Check payments', () {
      expect(
        autoOpenTarget(
          onboardingDone: true,
          accessGranted: true,
          paymentAppsChosen: true,
          waiting: 1,
        ),
        AutoOpenTarget.checkPayments,
      );
      expect(
        autoOpenTarget(
          onboardingDone: true,
          accessGranted: true,
          paymentAppsChosen: true,
          waiting: 0,
        ),
        isNull,
      );
    });
  });

  group('blocked guide', () {
    test('only a hand-installed APK on Android 13 or later starts on it', () {
      expect(
        OnboardingRules.accessStep(34, sideloaded: true),
        OnboardingStep.blocked,
      );
      expect(
        OnboardingRules.accessStep(33, sideloaded: true),
        OnboardingStep.blocked,
      );
      expect(
        OnboardingRules.accessStep(32, sideloaded: true),
        OnboardingStep.access,
      );
      expect(
        OnboardingRules.accessStep(34, sideloaded: false),
        OnboardingStep.access,
      );
    });

    test('the parts follow each other and the last one repeats', () {
      expect(
        OnboardingRules.guideAfter(AccessGuideStep.tryIt),
        AccessGuideStep.allow,
      );
      expect(
        OnboardingRules.guideAfter(AccessGuideStep.allow),
        AccessGuideStep.turnOn,
      );
      expect(
        OnboardingRules.guideAfter(AccessGuideStep.turnOn),
        AccessGuideStep.turnOn,
      );
    });

    test('the phone maker comes from the manufacturer or the brand', () {
      expect(OnboardingRules.phoneBrand('Xiaomi', 'Redmi'), PhoneBrand.xiaomi);
      expect(OnboardingRules.phoneBrand('Xiaomi', 'POCO'), PhoneBrand.xiaomi);
      expect(
        OnboardingRules.phoneBrand('samsung', 'samsung'),
        PhoneBrand.samsung,
      );
      expect(OnboardingRules.phoneBrand('OnePlus', 'OnePlus'), PhoneBrand.oppo);
      expect(OnboardingRules.phoneBrand('Google', 'google'), PhoneBrand.pixel);
      expect(OnboardingRules.phoneBrand('Acme', 'acme'), PhoneBrand.other);
      expect(OnboardingRules.phoneBrand('', ''), PhoneBrand.other);
    });

    test('the name shown is the brand, and nothing for an unknown maker', () {
      expect(OnboardingRules.phoneBrandName('Xiaomi', 'Redmi'), 'Redmi');
      expect(OnboardingRules.phoneBrandName('Xiaomi', 'POCO'), 'POCO');
      expect(OnboardingRules.phoneBrandName('samsung', 'samsung'), 'Samsung');
      expect(
        OnboardingRules.phoneBrandName('Google', 'google'),
        'Google Pixel',
      );
      expect(OnboardingRules.phoneBrandName('Acme', 'acme'), isNull);
      expect(OnboardingRules.phoneBrandName('', ''), isNull);
    });
  });
}
