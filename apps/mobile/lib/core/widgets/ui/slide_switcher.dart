import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Swaps [child] when its key changes: the old one slides up a little and
/// fades out while the new one slides in from below (a balance hero switching
/// between two figures). Instant when the platform asks for no animations.
class SlideSwitcher extends StatelessWidget {
  const SlideSwitcher({
    super.key,
    required this.child,
    this.duration = AppMotion.moderate3,
    this.distance = 0.25,
  });

  /// Give it a key that changes with what it shows.
  final Widget child;
  final Duration duration;

  /// How far the figures travel, as a fraction of their own height.
  final double distance;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : duration,
      switchInCurve: AppMotion.global,
      switchOutCurve: AppMotion.global,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (c, animation) {
        // The outgoing child runs the animation backwards, so it ends at
        // `begin`: above for the old figure, below for the new one.
        final incoming = c.key == child.key;
        final slide = Tween<Offset>(
          begin: Offset(0, incoming ? distance : -distance),
          end: Offset.zero,
        ).animate(animation);
        // Only the second half of the time is visible, so the old figure is
        // gone before the new one shows: they never overlap.
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0.5, 1),
          ),
          child: SlideTransition(position: slide, child: c),
        );
      },
      child: child,
    );
  }
}
