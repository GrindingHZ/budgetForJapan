import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'meter_bar.dart';

/// What a [BlockingProgressView] says: a title, a muted line with the step
/// it is on, and how far along it is (0–1) when that is known.
@immutable
class ProgressStatus {
  const ProgressStatus(this.title, {this.detail, this.fraction});

  final String title;
  final String? detail;

  /// Null shows a spinner; a value shows a bar.
  final double? fraction;
}

/// A whole screen that says something long is running: a green spinner (or
/// a [MeterBar] when the progress is known), a title and the current step.
/// Flat, on the screen background, like the rest of the app.
class BlockingProgressView extends StatelessWidget {
  const BlockingProgressView({super.key, required this.status});

  final ProgressStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fraction = status.fraction;
    return Material(
      color: c.bg,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: AppSize.iconL + AppSpace.s16,
                  child: Center(
                    child: fraction == null
                        ? SizedBox.square(
                            key: const Key('blocking-progress-spinner'),
                            dimension: AppSize.iconL + AppSpace.s8,
                            child: CircularProgressIndicator(
                              strokeWidth: 4,
                              strokeCap: StrokeCap.round,
                              color: c.bgPrimary,
                              backgroundColor: c.bgPrimaryWash,
                            ),
                          )
                        : SizedBox(
                            key: const Key('blocking-progress-bar'),
                            width: 240,
                            child: MeterBar(
                              value: fraction.clamp(0.0, 1.0),
                              max: 1,
                              trackColor: c.bgPrimaryWash,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpace.s24),
                Text(
                  status.title,
                  key: const Key('blocking-progress-title'),
                  textAlign: TextAlign.center,
                  style: AppText.title3.copyWith(color: c.fg),
                ),
                if (status.detail != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      status.detail!,
                      key: const Key('blocking-progress-detail'),
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: c.fgMuted),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Covers the app with a [BlockingProgressView] that follows [status] while
/// [task] runs. Back and taps do nothing until it ends; then the view goes
/// and the task's value (or error) comes back.
Future<T> runWithBlockingProgress<T>(
  BuildContext context, {
  required ValueListenable<ProgressStatus> status,
  required Future<T> Function() task,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = PageRouteBuilder<void>(
    opaque: true,
    barrierDismissible: false,
    transitionDuration: AppMotion.moderate2,
    reverseTransitionDuration: AppMotion.fast2,
    pageBuilder: (_, _, _) => PopScope(
      canPop: false,
      child: ValueListenableBuilder<ProgressStatus>(
        valueListenable: status,
        builder: (_, s, _) => BlockingProgressView(status: s),
      ),
    ),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  unawaited(navigator.push(route));
  try {
    return await task();
  } finally {
    if (route.isActive) navigator.removeRoute(route);
  }
}
