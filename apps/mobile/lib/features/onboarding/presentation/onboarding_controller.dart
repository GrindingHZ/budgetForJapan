import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/device_control.dart';
import '../domain/onboarding_rules.dart';

class OnboardingState {
  const OnboardingState({
    this.step = OnboardingStep.welcome,
    this.openedSettings = false,
    this.batteryUnrestricted = false,
    this.xiaomi = false,
    this.device = const DeviceInfo(),
    this.guide = AccessGuideStep.tryIt,
    this.guideOpened,
    this.guideMissed = false,
  });

  final OnboardingStep step;
  final bool openedSettings;
  final bool batteryUnrestricted;
  final bool xiaomi;

  /// The phone, for the brand's own wording in the blocked guide.
  final DeviceInfo device;

  /// The part of the blocked guide to do now.
  final AccessGuideStep guide;

  /// The part whose settings page is open (null when none is).
  final AccessGuideStep? guideOpened;

  /// The last part was tried and access is still off.
  final bool guideMissed;

  OnboardingState copyWith({
    OnboardingStep? step,
    bool? openedSettings,
    bool? batteryUnrestricted,
    bool? xiaomi,
    DeviceInfo? device,
    AccessGuideStep? guide,
    AccessGuideStep? Function()? guideOpened,
    bool? guideMissed,
  }) => OnboardingState(
    step: step ?? this.step,
    openedSettings: openedSettings ?? this.openedSettings,
    batteryUnrestricted: batteryUnrestricted ?? this.batteryUnrestricted,
    xiaomi: xiaomi ?? this.xiaomi,
    device: device ?? this.device,
    guide: guide ?? this.guide,
    guideOpened: guideOpened == null ? this.guideOpened : guideOpened(),
    guideMissed: guideMissed ?? this.guideMissed,
  );
}

/// Onboarding (BR-BG-02/03): notification access, Payment apps, battery steps
/// (Xiaomi Autostart) and the Force-stop warning.
class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  Future<int> _sdk() async {
    try {
      return await ref.read(deviceControlProvider).sdkInt();
    } catch (_) {
      return 0;
    }
  }

  /// Leaves the welcome screen. A hand-installed APK on Android 13 or later
  /// goes straight to the blocked guide, because Android will refuse the first try.
  Future<void> start() async {
    var device = const DeviceInfo();
    try {
      device = await ref.read(deviceControlProvider).deviceInfo();
    } catch (_) {}
    if (!ref.mounted) return;
    state = state.copyWith(
      device: device,
      step: OnboardingRules.accessStep(
        device.sdkInt,
        sideloaded: device.sideloaded,
      ),
    );
  }

  Future<void> openAccess() async {
    state = state.copyWith(openedSettings: true);
    await ref.read(listenerControlProvider).openAccessSettings();
  }

  /// Makes [part] the one to do now (the user tapped it to redo or skip ahead).
  void showGuide(AccessGuideStep part) =>
      state = state.copyWith(guide: part, guideMissed: false);

  /// Opens the settings page of one part of the blocked guide.
  Future<void> openGuide(AccessGuideStep part) async {
    state = state.copyWith(openedSettings: true, guideOpened: () => part);
    if (part == AccessGuideStep.allow) {
      await ref.read(deviceControlProvider).openAppInfo();
    } else {
      await ref.read(listenerControlProvider).openAccessSettings();
    }
  }

  /// Back in the app (or a manual check): moves on when access is granted.
  Future<void> onResume() async {
    final listener = ref.read(listenerControlProvider);
    bool granted;
    try {
      granted = await listener.isAccessGranted();
    } catch (_) {
      granted = false;
    }
    final next = OnboardingRules.onResume(
      state.step,
      await _sdk(),
      accessGranted: granted,
      openedSettings: state.openedSettings,
    );
    if (next == OnboardingStep.apps && state.step != OnboardingStep.apps) {
      // Access is on: start the keep-alive service, the watchdog and a rebind.
      try {
        await listener.ensureActive();
      } catch (_) {}
    }
    if (!ref.mounted) return;
    final opened = state.guideOpened;
    final fromAccessStep =
        state.step == OnboardingStep.access && next == OnboardingStep.blocked;
    state = state.copyWith(
      step: next,
      openedSettings: false,
      guideOpened: () => null,
      // From the plain access step the first try is behind us: go on to "allow".
      guide: fromAccessStep
          ? AccessGuideStep.allow
          : opened == null
          ? null
          : OnboardingRules.guideAfter(opened),
      guideMissed: opened == AccessGuideStep.turnOn && !granted,
    );
    if (state.step == OnboardingStep.running) await _readBackground();
  }

  void appsDone() async {
    state = state.copyWith(step: OnboardingStep.running);
    await _readBackground();
  }

  Future<void> _readBackground() async {
    final listener = ref.read(listenerControlProvider);
    try {
      state = state.copyWith(
        batteryUnrestricted: await listener.isBatteryOptimizationIgnored(),
        xiaomi: await listener.isXiaomiFamily(),
      );
    } catch (_) {}
  }

  Future<void> openBattery() =>
      ref.read(listenerControlProvider).openBatteryOptimizationSettings();

  Future<void> openAutostart() async {
    try {
      await ref.read(listenerControlProvider).openBackgroundSettings();
    } catch (_) {}
  }

  void runningDone() => state = state.copyWith(step: OnboardingStep.ready);

  /// Marks onboarding done (it is not shown again).
  Future<void> finish() =>
      ref.read(prefsProvider).setBool(OnboardingKeys.done, true);
}

final onboardingControllerProvider =
    NotifierProvider.autoDispose<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );
