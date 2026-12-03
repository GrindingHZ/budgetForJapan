import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/onboarding_rules.dart';

class OnboardingState {
  const OnboardingState({
    this.step = OnboardingStep.welcome,
    this.openedSettings = false,
    this.batteryUnrestricted = false,
    this.xiaomi = false,
  });

  final OnboardingStep step;
  final bool openedSettings;
  final bool batteryUnrestricted;
  final bool xiaomi;

  OnboardingState copyWith({
    OnboardingStep? step,
    bool? openedSettings,
    bool? batteryUnrestricted,
    bool? xiaomi,
  }) => OnboardingState(
    step: step ?? this.step,
    openedSettings: openedSettings ?? this.openedSettings,
    batteryUnrestricted: batteryUnrestricted ?? this.batteryUnrestricted,
    xiaomi: xiaomi ?? this.xiaomi,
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

  void start() => state = state.copyWith(step: OnboardingStep.access);

  Future<void> openAccess() async {
    state = state.copyWith(openedSettings: true);
    await ref.read(listenerControlProvider).openAccessSettings();
  }

  Future<void> openAppInfo() => ref.read(deviceControlProvider).openAppInfo();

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
    state = state.copyWith(step: next, openedSettings: false);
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
