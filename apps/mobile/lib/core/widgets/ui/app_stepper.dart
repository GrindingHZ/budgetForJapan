import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';

/// Where a step is in the flow.
enum AppStepState { done, current, todo }

/// One step of an [AppStepper].
@immutable
class AppStep {
  const AppStep({required this.title, this.description, required this.state});

  final String title;
  final String? description;
  final AppStepState state;
}

/// Vertical steps: check for done, numbered circles otherwise, joined by a
/// connector line that turns primary behind finished steps.
class AppStepper extends StatelessWidget {
  const AppStepper({super.key, required this.steps});

  final List<AppStep> steps;

  static const _dot = 32.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: _dot,
                  child: Column(
                    children: [
                      _Dot(
                        key: Key('step-$i-${steps[i].state.name}'),
                        number: i + 1,
                        state: steps[i].state,
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(
                              vertical: AppSpace.s4,
                            ),
                            decoration: BoxDecoration(
                              color: steps[i].state == AppStepState.done
                                  ? c.bgPrimary
                                  : c.bgTertiary,
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s16),
                Expanded(
                  child: Semantics(
                    label: switch (steps[i].state) {
                      AppStepState.done => l.uiStepDone,
                      AppStepState.current => l.uiStepCurrent,
                      AppStepState.todo => l.uiStepTodo,
                    },
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: AppSpace.s4,
                        bottom: i < steps.length - 1 ? AppSpace.s24 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].title,
                            style: AppText.headline.copyWith(
                              color: steps[i].state == AppStepState.todo
                                  ? c.fgMuted
                                  : c.fg,
                            ),
                          ),
                          if (steps[i].description != null)
                            Text(
                              steps[i].description!,
                              style: AppText.label2.copyWith(color: c.fgMuted),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({super.key, required this.number, required this.state});

  final int number;
  final AppStepState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, border) = switch (state) {
      AppStepState.done => (c.bgPrimary, c.fgOnPrimary, null),
      AppStepState.current => (c.bgInverse, c.fgInverse, null),
      AppStepState.todo => (c.bg, c.fgMuted, c.bgTertiary),
    };
    return Container(
      width: AppStepper._dot,
      height: AppStepper._dot,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: border == null ? null : Border.all(color: border, width: 2),
      ),
      alignment: Alignment.center,
      child: state == AppStepState.done
          ? Icon(PhosphorIconsBold.check, size: AppSize.iconS, color: fg)
          : Text(
              '$number',
              style: AppText.money(AppText.label1).copyWith(color: fg),
            ),
    );
  }
}

/// A small icon + text line, e.g. the green "Approx. 2 min" under a title.
class MetaLine extends StatelessWidget {
  const MetaLine({
    super.key,
    required this.text,
    this.icon = PhosphorIconsRegular.clock,
    this.color,
  });

  final String text;
  final IconData icon;

  /// Defaults to the positive colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.colors.fgPositive;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppSize.iconS, color: fg),
        const SizedBox(width: AppSpace.s6),
        Flexible(
          child: Text(text, style: AppText.label1.copyWith(color: fg)),
        ),
      ],
    );
  }
}
