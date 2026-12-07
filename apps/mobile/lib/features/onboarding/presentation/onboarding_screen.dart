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

  /// "Your phone: Redmi, Android 14", or null when the maker is not one we know.
  String? _phoneLine(AppLocalizations l, OnboardingState state) {
    final d = state.device;
    final name = OnboardingRules.phoneBrandName(d.manufacturer, d.brand);
    if (name == null) return null;
    return d.release.isEmpty
        ? l.onbPhoneBrand(name)
        : l.onbPhone(name, d.release);
  }

  String _guideTitle(AppLocalizations l, AccessGuideStep part) =>
      switch (part) {
        AccessGuideStep.tryIt => l.onbGuideTryTitle,
        AccessGuideStep.allow => l.onbGuideAllowTitle,
        AccessGuideStep.turnOn => l.onbGuideTurnOnTitle,
      };

  /// The steps in the phone maker's own words where its pages differ.
  String _guideBody(
    AppLocalizations l,
    AccessGuideStep part,
    OnboardingState state,
  ) {
    final brand = OnboardingRules.phoneBrand(
      state.device.manufacturer,
      state.device.brand,
    );
    return switch (part) {
      AccessGuideStep.tryIt => l.onbGuideTryBody,
      AccessGuideStep.allow =>
        brand == PhoneBrand.xiaomi
            ? l.onbGuideAllowBodyXiaomi
            : l.onbGuideAllowBody,
      AccessGuideStep.turnOn =>
        brand == PhoneBrand.xiaomi
            ? l.onbGuideTurnOnBodyXiaomi
            : l.onbGuideTurnOnBody,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return switch (state.step) {
      OnboardingStep.welcome => _OnboardingPage(
        illustration: BoLuiIllustration.getStarted,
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
        illustration: BoLuiIllustration.readNotifications,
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
        title: l.onbBlockedTitle,
        body: l.onbBlockedBody,
        meta: _phoneLine(l, state),
        metaIcon: PhosphorIconsRegular.deviceMobile,
        content: [
          for (final part in AccessGuideStep.values)
            _GuidePart(
              key: Key('onb-guide-${part.name}'),
              number: part.index + 1,
              title: _guideTitle(l, part),
              body: _guideBody(l, part, state),
              state: part.index < state.guide.index
                  ? AppStepState.done
                  : part == state.guide
                  ? AppStepState.current
                  : AppStepState.todo,
              sketch: _Sketch(part),
              onTap: () => controller.showGuide(part),
            ),
          if (state.guideMissed)
            Padding(
              key: const Key('onb-guide-missed'),
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.gutter,
                0,
              ),
              child: MetaLine(
                text: l.onbGuideMissed,
                icon: PhosphorIconsRegular.warning,
                color: c.fgWarning,
              ),
            ),
        ],
        actions: [
          PrimaryButton(
            key: const Key('onb-guide-action'),
            label: switch (state.guide) {
              AccessGuideStep.tryIt => l.onbGuideTryAction,
              AccessGuideStep.allow => l.onbGuideAllowAction,
              AccessGuideStep.turnOn => l.onbGuideTurnOnAction,
            },
            onPressed: () => controller.openGuide(state.guide),
          ),
        ],
      ),
      OnboardingStep.apps => _OnboardingPage(
        step: 2,
        illustration: BoLuiIllustration.phoneAlert,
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
        illustration: BoLuiIllustration.secure,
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
        illustration: BoLuiIllustration.success,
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
/// an illustration, big title, muted body, an optional time estimate, content, and
/// the actions pinned at the bottom.
class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    this.step,
    this.illustration,
    required this.title,
    required this.body,
    this.meta,
    this.metaIcon,
    this.content = const [],
    required this.actions,
  });

  final int? step;
  final BoLuiIllustration? illustration;
  final String title;
  final String body;
  final String? meta;

  /// The icon of [meta]. Null keeps the clock of a time estimate.
  final IconData? metaIcon;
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
                  top: AppSpace.s16,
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
                        if (illustration != null) ...[
                          Illustration(illustration!, size: 120),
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
                          metaIcon == null
                              ? MetaLine(text: meta!)
                              : MetaLine(
                                  text: meta!,
                                  icon: metaIcon!,
                                  color: c.fgMuted,
                                ),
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

/// One part of the blocked guide: a numbered dot, the title, and for the part
/// to do now, the instructions and a sketch of the Android page it opens.
class _GuidePart extends StatelessWidget {
  const _GuidePart({
    super.key,
    required this.number,
    required this.title,
    required this.body,
    required this.state,
    required this.sketch,
    required this.onTap,
  });

  final int number;
  final String title;
  final String body;
  final AppStepState state;
  final Widget sketch;
  final VoidCallback onTap;

  static const _dot = 32.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = state == AppStepState.current;
    final done = state == AppStepState.done;
    return InkWell(
      onTap: current ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: AppSpace.s12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: _dot,
              height: _dot,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: state == AppStepState.todo ? c.bgTertiary : c.bgPrimary,
              ),
              child: done
                  ? Icon(
                      PhosphorIconsBold.check,
                      size: 16,
                      color: c.fgOnPrimary,
                    )
                  : Text(
                      '$number',
                      style: AppText.label1.copyWith(
                        color: current ? c.fgOnPrimary : c.fgMuted,
                      ),
                    ),
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s4),
                    child: Text(
                      title,
                      style: AppText.headline.copyWith(
                        color: current ? c.fg : c.fgMuted,
                      ),
                    ),
                  ),
                  if (current) ...[
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      body,
                      style: AppText.label2.copyWith(color: c.fgMuted),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    ExcludeSemantics(child: sketch),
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

/// A plain drawing of the Android settings page a guide part opens, with the
/// thing to tap marked. The labels are Android's own, so they are not translated.
class _Sketch extends StatelessWidget {
  const _Sketch(this.part);

  final AccessGuideStep part;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = AppText.label1.copyWith(color: c.fg);
    final sub = AppText.caption.copyWith(color: c.fgMuted);
    Widget ring(Widget child) => Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: c.bgPrimary, width: 2),
      ),
      child: child,
    );
    final Widget child = switch (part) {
      AccessGuideStep.tryIt => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Allow notification access', style: title),
                    Text('Controlled by Restricted Setting', style: sub),
                  ],
                ),
              ),
              Icon(PhosphorIconsFill.toggleLeft, size: 36, color: c.lineHeavy),
            ],
          ),
          Divider(height: AppSpace.s16, color: c.line),
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.shieldWarning,
                size: 18,
                color: c.fgWarning,
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(child: Text('App was denied access', style: sub)),
            ],
          ),
        ],
      ),
      AccessGuideStep.allow => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsRegular.arrowLeft, size: 18, color: c.fgMuted),
              const SizedBox(width: AppSpace.s8),
              Expanded(child: Text('App info', style: title)),
              ring(
                Icon(
                  PhosphorIconsBold.dotsThreeVertical,
                  size: 18,
                  color: c.fg,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s12,
              vertical: AppSpace.s8,
            ),
            decoration: BoxDecoration(
              color: c.bgElevated,
              borderRadius: BorderRadius.circular(AppRadius.r8),
              border: Border.all(color: c.bgPrimary, width: 2),
            ),
            child: Text('Allow restricted settings', style: title),
          ),
        ],
      ),
      AccessGuideStep.turnOn => Row(
        children: [
          Expanded(child: Text('Allow notification access', style: title)),
          Icon(PhosphorIconsFill.toggleRight, size: 36, color: c.bgPrimary),
        ],
      ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: BoxDecoration(
        color: c.bgAlternate,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}
