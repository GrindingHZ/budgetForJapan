/// The steps of onboarding, in order. The blocked guide replaces the access step.
enum OnboardingStep { welcome, access, blocked, apps, running, ready }

/// The three parts of the blocked guide, in the only order Android accepts:
/// the menu of [allow] does not exist until Android has refused [tryIt] once.
enum AccessGuideStep { tryIt, allow, turnOn }

/// Phone makers whose settings pages are worded differently.
enum PhoneBrand { xiaomi, samsung, oppo, vivo, huawei, pixel, other }

/// The onboarding rules (Koban OnboardingRules, BR-BG-03).
abstract final class OnboardingRules {
  /// Only a new user sees onboarding. Anyone with access or a saved app choice is an existing user.
  static bool shouldShow({
    required bool done,
    required bool accessGranted,
    required bool paymentAppsChosen,
  }) => !done && !accessGranted && !paymentAppsChosen;

  /// Android 13 and later can block notification access for a sideloaded app until the user allows it.
  static bool blockedHelp(
    int sdkInt, {
    required bool openedSettings,
    required bool accessGranted,
  }) => sdkInt >= 33 && openedSettings && !accessGranted;

  /// A hand-installed APK on Android 13 or later: access is locked from the start,
  /// so onboarding opens the blocked guide instead of the plain access step.
  static bool restrictedInstall(int sdkInt, {required bool sideloaded}) =>
      sdkInt >= 33 && sideloaded;

  /// The access step to start on.
  static OnboardingStep accessStep(int sdkInt, {required bool sideloaded}) =>
      restrictedInstall(sdkInt, sideloaded: sideloaded)
      ? OnboardingStep.blocked
      : OnboardingStep.access;

  /// The part of the guide to show after coming back, still without access,
  /// from the settings page that [opened] led to.
  static AccessGuideStep guideAfter(AccessGuideStep opened) => switch (opened) {
    AccessGuideStep.tryIt => AccessGuideStep.allow,
    AccessGuideStep.allow => AccessGuideStep.turnOn,
    AccessGuideStep.turnOn => AccessGuideStep.turnOn,
  };

  /// The maker, from `Build.MANUFACTURER` and `Build.BRAND`.
  static PhoneBrand phoneBrand(String manufacturer, String brand) {
    final names = {
      manufacturer.trim().toLowerCase(),
      brand.trim().toLowerCase(),
    };
    bool any(Set<String> known) => names.intersection(known).isNotEmpty;
    if (any(const {'xiaomi', 'redmi', 'poco', 'blackshark'})) {
      return PhoneBrand.xiaomi;
    }
    if (any(const {'samsung'})) return PhoneBrand.samsung;
    if (any(const {'oppo', 'realme', 'oneplus'})) return PhoneBrand.oppo;
    if (any(const {'vivo', 'iqoo'})) return PhoneBrand.vivo;
    if (any(const {'huawei', 'honor'})) return PhoneBrand.huawei;
    if (any(const {'google'})) return PhoneBrand.pixel;
    return PhoneBrand.other;
  }

  /// The name to show for the phone ("Redmi", "Samsung"), or null when the
  /// maker is not one we know, so no name is shown.
  static String? phoneBrandName(String manufacturer, String brand) {
    if (phoneBrand(manufacturer, brand) == PhoneBrand.other) return null;
    const names = {
      'xiaomi': 'Xiaomi',
      'redmi': 'Redmi',
      'poco': 'POCO',
      'blackshark': 'Black Shark',
      'samsung': 'Samsung',
      'oppo': 'OPPO',
      'realme': 'realme',
      'oneplus': 'OnePlus',
      'vivo': 'vivo',
      'iqoo': 'iQOO',
      'huawei': 'Huawei',
      'honor': 'Honor',
      'google': 'Google Pixel',
    };
    return names[brand.trim().toLowerCase()] ??
        names[manufacturer.trim().toLowerCase()];
  }

  /// The step after the user comes back from the access settings.
  static OnboardingStep afterSettings(
    OnboardingStep step,
    int sdkInt, {
    required bool accessGranted,
  }) {
    if (step != OnboardingStep.access && step != OnboardingStep.blocked) {
      return step;
    }
    if (accessGranted) return OnboardingStep.apps;
    if (blockedHelp(sdkInt, openedSettings: true, accessGranted: false)) {
      return OnboardingStep.blocked;
    }
    return step;
  }

  /// Back in the app: granted access moves on even when the user did not use our button.
  static OnboardingStep onResume(
    OnboardingStep step,
    int sdkInt, {
    required bool accessGranted,
    required bool openedSettings,
  }) {
    if (accessGranted &&
        (step == OnboardingStep.access || step == OnboardingStep.blocked)) {
      return OnboardingStep.apps;
    }
    if (openedSettings) {
      return afterSettings(step, sdkInt, accessGranted: accessGranted);
    }
    return step;
  }

  /// The steps the bar counts: Notifications, Payment apps, Keep it running.
  static const stepCount = 3;

  /// The number of the step in "Step n of 3". Welcome and Ready have none.
  static int? stepNumber(OnboardingStep step) => switch (step) {
    OnboardingStep.welcome => null,
    OnboardingStep.access || OnboardingStep.blocked => 1,
    OnboardingStep.apps => 2,
    OnboardingStep.running => 3,
    OnboardingStep.ready => null,
  };
}

/// The page the app opens by itself when it comes to the front (Koban AutoOpen).
enum AutoOpenTarget { onboarding, paymentApps, checkPayments }

/// BR-CHK-07 and onboarding first: onboarding, then the payment apps picker,
/// then Check payments when cards wait. Null opens nothing.
AutoOpenTarget? autoOpenTarget({
  required bool onboardingDone,
  required bool accessGranted,
  required bool paymentAppsChosen,
  required int waiting,
}) {
  if (OnboardingRules.shouldShow(
    done: onboardingDone,
    accessGranted: accessGranted,
    paymentAppsChosen: paymentAppsChosen,
  )) {
    return AutoOpenTarget.onboarding;
  }
  if (accessGranted && !paymentAppsChosen) return AutoOpenTarget.paymentApps;
  return waiting > 0 ? AutoOpenTarget.checkPayments : null;
}

/// Settings keys of onboarding.
abstract final class OnboardingKeys {
  static const done = 'onboarding_done';
}
