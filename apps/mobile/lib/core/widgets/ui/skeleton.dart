import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// A grey placeholder block with a slow opacity pulse (no shimmer).
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = AppRadius.r8,
  });

  const Skeleton.circle({super.key, double size = AppSize.media})
    : width = size,
      height = size,
      radius = AppRadius.pill;

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.slow4,
    lowerBound: 0.5,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: context.colors.bgSecondary,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    ),
  );
}

/// Placeholder shaped like a [ListCell] with media and a value.
class SkeletonListCell extends StatelessWidget {
  const SkeletonListCell({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(
      horizontal: AppSpace.gutter,
      vertical: AppSpace.s12,
    ),
    child: Row(
      children: [
        Skeleton.circle(),
        SizedBox(width: AppSpace.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 140, height: 14),
              SizedBox(height: AppSpace.s8),
              Skeleton(width: 88, height: 12),
            ],
          ),
        ),
        Skeleton(width: 64, height: 14),
      ],
    ),
  );
}
