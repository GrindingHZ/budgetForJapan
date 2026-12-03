import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/push_once.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/ui/ui.dart';
import '../domain/onboarding_rules.dart';
import '../../../core/widgets/page_parts.dart';
import 'onboarding_controller.dart';

/// Onboarding (spec 10.1, BR-BG-02/03): an overview of the three set-up
/// steps, one flow screen per step, then a done screen.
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

  /// The set-up steps as a stepper, [done] of them finished.
  List<AppStep> _steps(AppLocalizations l, int done) => [
    for (final (i, title) in [
      l.onbAccessTitle,
      l.onbAppsTitle,
      l.onbRunningTitle,
    ].indexed)
      AppStep(
        title: title,
        description: done > i ? null : l.uiApproxMinutes(1),
        state: done > i
            ? AppStepState.done
            : done == i
            ? AppStepState.current
            : AppStepState.todo,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return switch (state.step) {
      OnboardingStep.welcome => _OnboardingPage(
        title: l.onbWelcomeTitle,
        body: l.onbWelcomeBody,
        content: [
          _Overview(
            title: l.onbSetupTitle,
            meta: l.uiApproxMinutes(OnboardingRules.stepCount),
            steps: _steps(l, 0),
          ),
        ],
        actions: [
          PrimaryButton(
            key: const Key('onb-start'),
            label: l.getStarted,
            onPressed: controller.start,
          ),
        ],
      ),
      OnboardingStep.access => _OnboardingPage(
        step: 1,
        media: const IconCircle.primary(
          PhosphorIconsRegular.bellRinging,
          size: 56,
        ),
        title: l.onbAccessTitle,
        body: l.onbAccessBody,
        meta: l.uiApproxMinutes(1),
        actions: [
          PrimaryButton(
            key: const Key('onb-access'),
            label: l.turnOnAccess,
            onPressed: controller.openAccess,
          ),
          TertiaryButton(
            label: l.next,
            expand: true,
            onPressed: controller.onResume,
          ),
        ],
      ),
      OnboardingStep.blocked => _OnboardingPage(
        step: 1,
        media: IconCircle.category(
          PhosphorIconsRegular.shieldWarning,
          tint: c.fgWarning,
          size: 56,
        ),
        title: l.onbBlockedTitle,
        body: l.onbBlockedBody,
        actions: [
          PrimaryButton(
            key: const Key('onb-app-info'),
            label: l.openAppInfo,
            onPressed: controller.openAppInfo,
          ),
          SecondaryButton(
            label: l.turnOnAccess,
            onPressed: controller.openAccess,
          ),
        ],
      ),
      OnboardingStep.apps => _OnboardingPage(
        step: 2,
        media: const IconCircle.primary(
          PhosphorIconsRegular.squaresFour,
          size: 56,
        ),
        title: l.onbAppsTitle,
        body: l.paymentAppsBody,
        meta: l.uiApproxMinutes(1),
        actions: [
          PrimaryButton(
            key: const Key('onb-apps'),
            label: l.onbPickApps,
            onPressed: () async {
              final opened = context.pushOnce<bool>(Routes.paymentApps);
              if (opened == null) return;
              await opened;
              controller.appsDone();
            },
          ),
        ],
      ),
      OnboardingStep.running => _OnboardingPage(
        step: 3,
        media: const IconCircle.primary(
          PhosphorIconsRegular.batteryCharging,
          size: 56,
        ),
        title: l.onbRunningTitle,
        body: l.onbRunningBody,
        meta: l.uiApproxMinutes(1),
        content: [
          GuideTile(
            media: state.batteryUnrestricted
                ? IconCircle.category(
                    PhosphorIconsRegular.check,
                    tint: c.fgPositive,
                  )
                : const IconCircle(PhosphorIconsRegular.batteryFull),
            title: l.batteryTitle,
            body: state.batteryUnrestricted ? l.batteryDone : l.batteryBody,
            actionLabel: state.batteryUnrestricted
                ? null
                : l.openBatterySettings,
            onAction: controller.openBattery,
          ),
          if (state.xiaomi)
            GuideTile(
              key: const Key('onb-xiaomi'),
              media: const IconCircle(PhosphorIconsRegular.rocketLaunch),
              title: l.xiaomiTitle,
              body: l.xiaomiBody,
              actionLabel: l.openAutostart,
              onAction: controller.openAutostart,
            ),
          GuideTile(
            key: const Key('onb-force-stop'),
            media: IconCircle.category(
              PhosphorIconsRegular.warning,
              tint: c.fgWarning,
            ),
            title: l.forceStopTitle,
            body: l.forceStopBody,
          ),
        ],
        actions: [
          PrimaryButton(
            key: const Key('onb-running-next'),
            label: l.next,
            onPressed: controller.runningDone,
          ),
        ],
      ),
      OnboardingStep.ready => _OnboardingPage(
        media: const IconCircle.primary(
          PhosphorIconsFill.checkCircle,
          size: 56,
        ),
        title: l.onbReadyTitle,
        body: l.onbReadyBody,
        content: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: AppStepper(steps: _steps(l, OnboardingRules.stepCount)),
          ),
        ],
        actions: [
          PrimaryButton(
            key: const Key('onb-finish'),
            label: l.finishOnboarding,
            onPressed: () async {
              await controller.finish();
              if (context.mounted) context.go(Routes.home);
            },
          ),
        ],
      ),
    };
  }
}

/// One onboarding screen: the mark (and "Step n of 3" with a progress bar),
/// an icon, big title, muted body, an optional time estimate, content, and
/// the actions pinned at the bottom.
class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    this.step,
    this.media,
    required this.title,
    required this.body,
    this.meta,
    this.content = const [],
    required this.actions,
  });

  final int? step;
  final Widget? media;
  final String title;
  final String body;
  final String? meta;
  final List<Widget> content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final n = step;
    return Scaffold(
      appBar: AppTopBar(
        nav: TopBarNav.none,
        leading: const BoLuiMark(size: 28),
        action: n == null
            ? null
            : Text(
                l.onbStep(n, OnboardingRules.stepCount),
                key: const Key('onb-step'),
                style: AppText.label1.copyWith(color: c.fgMuted),
              ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (n != null) _Progress(step: n, of: OnboardingRules.stepCount),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(
                  top: AppSpace.s24,
                  bottom: AppSpace.s24,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.gutter,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (media != null) ...[
                          media!,
                          const SizedBox(height: AppSpace.s24),
                        ],
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: AppText.title1.copyWith(color: c.fg),
                          ),
                        ),
                        const SizedBox(height: AppSpace.s8),
                        Text(
                          body,
                          style: AppText.body.copyWith(color: c.fgMuted),
                        ),
                        if (meta != null) ...[
                          const SizedBox(height: AppSpace.s12),
                          MetaLine(text: meta!),
                        ],
                      ],
                    ),
                  ),
                  if (content.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s24),
                    ...content,
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.gutter,
                AppSpace.s16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, a) in actions.indexed) ...[
                    if (i > 0) const SizedBox(height: AppSpace.s8),
                    a,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The set-up overview on the welcome screen.
class _Overview extends StatelessWidget {
  const _Overview({
    required this.title,
    required this.meta,
    required this.steps,
  });

  final String title;
  final String meta;
  final List<AppStep> steps;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title3.copyWith(color: c.fg)),
          const SizedBox(height: AppSpace.s4),
          MetaLine(text: meta),
          const SizedBox(height: AppSpace.s24),
          AppStepper(steps: steps),
        ],
      ),
    );
  }
}

/// Thin segmented progress under the top bar.
class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.of});

  final int step;
  final int of;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: Row(
          children: [
            for (var i = 1; i <= of; i++) ...[
              if (i > 1) const SizedBox(width: AppSpace.s4),
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.moderate2,
                  curve: AppMotion.global,
                  height: AppSpace.s4,
                  decoration: BoxDecoration(
                    color: i <= step ? c.bgPrimary : c.bgTertiary,
                    borderRadius: BorderRadius.circular(AppSpace.s2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
