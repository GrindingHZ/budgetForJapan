import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/tokens.dart';

/// Says "you can tap this" once: a hand fades in at [alignment] over
/// [child], taps twice with a ripple, and fades out. With reduced motion the
/// hand holds still for the same time. Decorative; [onDone] fires at the end.
class TapHint extends StatefulWidget {
  const TapHint({
    super.key,
    required this.active,
    required this.child,
    this.alignment = AlignmentDirectional.bottomEnd,
    this.delay = const Duration(milliseconds: 600),
    this.onDone,
  });

  final bool active;
  final Widget child;
  final AlignmentGeometry alignment;
  final Duration delay;
  final VoidCallback? onDone;

  static const duration = Duration(milliseconds: 2400);

  @override
  State<TapHint> createState() => _TapHintState();
}

class _TapHintState extends State<TapHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + TapHint.duration,
  )..addStatusListener(_status);

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.forward();
  }

  @override
  void didUpdateWidget(TapHint old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
    if (!widget.active && old.active) _c.reset();
  }

  void _status(AnimationStatus s) {
    if (s == AnimationStatus.completed) widget.onDone?.call();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final total = _c.duration!.inMilliseconds;
    final start = widget.delay.inMilliseconds / total;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (widget.active)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final v = _c.value;
                    if (v < start || _c.isCompleted) {
                      return const SizedBox.shrink();
                    }
                    final t = (v - start) / (1 - start);
                    final opacity = t < 0.12
                        ? t / 0.12
                        : t > 0.88
                        ? (1 - t) / 0.12
                        : 1.0;
                    // Two presses, each a dip and a ripple.
                    final press = t < 0.2 || t > 0.8
                        ? 0.0
                        : ((t - 0.2) / 0.3) % 1;
                    final dip = still
                        ? 0.0
                        : press < 0.3
                        ? press / 0.3
                        : press < 0.6
                        ? 1 - (press - 0.3) / 0.3
                        : 0.0;
                    final ripple = still || press < 0.25 ? null : press;
                    return Align(
                      alignment: widget.alignment,
                      child: FractionalTranslation(
                        translation: const Offset(0, 0.55),
                        child: Opacity(
                          key: const Key('tap-hint'),
                          opacity: opacity.clamp(0.0, 1.0),
                          child: SizedBox.square(
                            dimension: 32,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.topCenter,
                              children: [
                                if (ripple != null)
                                  Positioned(
                                    top: -8,
                                    child: Opacity(
                                      opacity: (1 - ripple) * 0.6,
                                      child: Transform.scale(
                                        scale: 0.4 + ripple,
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: c.bgPrimary.withValues(
                                              alpha: 0.35,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Transform.translate(
                                  offset: Offset(0, -3 * dip),
                                  child: Transform.scale(
                                    scale: 1 - 0.12 * dip,
                                    child: Icon(
                                      PhosphorIconsFill.handTap,
                                      size: 28,
                                      color: c.fgPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}
