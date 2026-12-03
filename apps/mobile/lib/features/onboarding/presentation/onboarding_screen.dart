import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/push_once.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../domain/onboarding_rules.dart';
import 'onboarding_controller.dart';

/// Onboarding (spec 10.1, BR-BG-02/03).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      ref.read(onboardingControllerProvider.notifier).onResume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final n = OnboardingRules.stepNumber(state.step);

    final (title, body, actions) = switch (state.step) {
      OnboardingStep.welcome => (
        l.onbWelcomeTitle,
        l.onbWelcomeBody,
        <Widget>[
          FilledButton(
            key: const Key('onb-start'),
            onPressed: controller.start,
            child: Text(l.getStarted),
          ),
        ],
      ),
      OnboardingStep.access => (
        l.onbAccessTitle,
        l.onbAccessBody,
        <Widget>[
          FilledButton(
            key: const Key('onb-access'),
            onPressed: controller.openAccess,
            child: Text(l.turnOnAccess),
          ),
          TextButton(onPressed: controller.onResume, child: Text(l.next)),
        ],
      ),
      OnboardingStep.blocked => (
        l.onbBlockedTitle,
        l.onbBlockedBody,
        <Widget>[
          FilledButton(
            key: const Key('onb-app-info'),
            onPressed: controller.openAppInfo,
            child: Text(l.openAppInfo),
          ),
          OutlinedButton(
            onPressed: controller.openAccess,
            child: Text(l.turnOnAccess),
          ),
        ],
      ),
      OnboardingStep.apps => (
        l.onbAppsTitle,
        l.paymentAppsBody,
        <Widget>[
          FilledButton(
            key: const Key('onb-apps'),
            onPressed: () async {
              final opened = context.pushOnce<bool>(Routes.paymentApps);
              if (opened == null) return;
              await opened;
              controller.appsDone();
            },
            child: Text(l.paymentAppsTitle),
          ),
        ],
      ),
      OnboardingStep.running => (
        l.onbRunningTitle,
        l.onbRunningBody,
        <Widget>[
          _Step(
            icon: Icons.battery_charging_full,
            title: l.batteryTitle,
            body: state.batteryUnrestricted ? l.batteryDone : l.batteryBody,
            done: state.batteryUnrestricted,
            action: state.batteryUnrestricted
                ? null
                : TextButton(
                    onPressed: controller.openBattery,
                    child: Text(l.openBatterySettings),
                  ),
          ),
          if (state.xiaomi)
            _Step(
              key: const Key('onb-xiaomi'),
              icon: Icons.rocket_launch_outlined,
              title: l.xiaomiTitle,
              body: l.xiaomiBody,
              action: TextButton(
                onPressed: controller.openAutostart,
                child: Text(l.openAutostart),
              ),
            ),
          _Step(
            key: const Key('onb-force-stop'),
            icon: Icons.warning_amber_outlined,
            title: l.forceStopTitle,
            body: l.forceStopBody,
            color: c.warn,
          ),
          const SizedBox(height: BoLuiSpace.m),
          FilledButton(
            key: const Key('onb-running-next'),
            onPressed: controller.runningDone,
            child: Text(l.next),
          ),
        ],
      ),
      OnboardingStep.ready => (
        l.onbReadyTitle,
        l.onbReadyBody,
        <Widget>[
          FilledButton(
            key: const Key('onb-finish'),
            onPressed: () async {
              await controller.finish();
              if (context.mounted) context.go(Routes.home);
            },
            child: Text(l.finishOnboarding),
          ),
        ],
      ),
    };

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(BoLuiSpace.l),
          children: [
            const SizedBox(height: BoLuiSpace.l),
            Text(l.appTitle, style: BoLuiType.title.copyWith(color: c.primary)),
            if (n != null)
              Text(
                l.onbStep(n, OnboardingRules.stepCount),
                key: const Key('onb-step'),
                style: BoLuiType.label.copyWith(color: c.muted),
              ),
            const SizedBox(height: BoLuiSpace.l),
            Text(title, style: BoLuiType.display.copyWith(fontSize: 28)),
            const SizedBox(height: BoLuiSpace.m),
            Text(body, style: BoLuiType.body.copyWith(color: c.muted)),
            const SizedBox(height: BoLuiSpace.l),
            ...actions.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: BoLuiSpace.s),
                child: w,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.done = false,
    this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool done;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              done ? Icons.check_circle : icon,
              color: done ? c.received : (color ?? c.primary),
            ),
            const SizedBox(width: BoLuiSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: BoLuiType.label),
                  const SizedBox(height: BoLuiSpace.xs),
                  Text(body, style: BoLuiType.body),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
