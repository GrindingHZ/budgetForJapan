import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'meter_bar.dart';

/// A progress ring: [value] against [max], from 12 o'clock clockwise, with
/// an optional [center]. Past [max] the ring closes in [overColor]. A null
/// [max] (no target yet) draws the track only.
class DonutRing extends StatelessWidget {
  const DonutRing({
    super.key,
    required this.value,
    required this.max,
    this.color,
    this.overColor,
    this.trackColor,
    this.size = 56,
    this.stroke = 6,
    this.center,
    this.semanticLabel,
  });

  final double value;
  final double? max;

  /// Fill; defaults to the primary green.
  final Color? color;

  /// Fill past [max]; defaults to [BoLuiColors.fgNegative].
  final Color? overColor;

  /// Track; defaults to [BoLuiColors.bgSecondary].
  final Color? trackColor;
  final double size;
  final double stroke;
  final Widget? center;

  /// Read instead of the ring, e.g. "Needs: RM 820 of RM 1,500".
  final String? semanticLabel;

  /// The share of the ring filled, 0…1.
  static double fractionOf(double value, double? max) {
    if (max == null) return 0;
    if (max <= 0) return value > 0 ? 1 : 0;
    return (value / max).clamp(0.0, 1.0);
  }

  bool get over => max != null && value > max! && value > 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fill = over ? overColor ?? c.fgNegative : color ?? c.bgPrimary;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final ring = TweenAnimationBuilder<double>(
      tween: Tween(end: fractionOf(value, max)),
      duration: still ? Duration.zero : AppMotion.moderate3,
      curve: AppMotion.global,
      builder: (context, f, child) => CustomPaint(
        painter: DonutPainter(
          fraction: f,
          fill: fill,
          track: trackColor ?? c.bgSecondary,
          stroke: stroke,
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: center == null
            ? null
            : Center(
                child: Padding(
                  padding: EdgeInsets.all(stroke + AppSpace.s2),
                  child: FittedBox(fit: BoxFit.scaleDown, child: center),
                ),
              ),
      ),
    );
    if (semanticLabel == null) return ring;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(child: ring),
    );
  }
}

class DonutPainter extends CustomPainter {
  DonutPainter({
    required this.fraction,
    required this.fill,
    required this.track,
    required this.stroke,
  });

  final double fraction;
  final Color fill;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (fraction <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * fraction,
      false,
      paint
        ..color = fill
        ..strokeCap = fraction >= 1 ? StrokeCap.butt : StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(DonutPainter old) =>
      old.fraction != fraction ||
      old.fill != fill ||
      old.track != track ||
      old.stroke != stroke;
}

/// One whole split into parts around a ring, 12 o'clock clockwise, with a
/// small gap between parts and the rest as track; [targets] mark points on
/// the ring (e.g. the Needs and Needs + Wants targets).
class SplitDonut extends StatelessWidget {
  const SplitDonut({
    super.key,
    required this.segments,
    this.total,
    this.targets = const [],
    this.size = 200,
    this.stroke = 20,
    this.center,
    this.semanticLabel,
  });

  final List<BarSegment> segments;

  /// The whole; defaults to the sum of the parts.
  final double? total;

  /// Mark positions from the start, in the units of the parts.
  final List<double> targets;
  final double size;
  final double stroke;
  final Widget? center;

  /// Read instead of the joined segment labels.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sum = segments.fold<double>(0, (s, p) => s + math.max(p.value, 0));
    final whole = math.max(total ?? sum, sum);
    final label =
        semanticLabel ??
        [
          for (final s in segments)
            if (s.label != null) s.label!,
        ].join(', ');
    return Semantics(
      container: true,
      label: label.isEmpty ? null : label,
      child: CustomPaint(
        painter: _SplitPainter(
          parts: [
            if (whole > 0)
              for (final s in segments)
                if (s.value > 0) (s.value / whole, s.color),
          ],
          ticks: [
            if (whole > 0)
              for (final t in targets) (t / whole).clamp(0.0, 1.0),
          ],
          track: c.bgSecondary,
          tickColor: c.fg,
          stroke: stroke,
        ),
        child: SizedBox.square(
          dimension: size,
          child: center == null
              ? null
              : Center(
                  child: Padding(
                    padding: EdgeInsets.all(stroke + AppSpace.s8),
                    child: FittedBox(fit: BoxFit.scaleDown, child: center),
                  ),
                ),
        ),
      ),
    );
  }
}

class _SplitPainter extends CustomPainter {
  _SplitPainter({
    required this.parts,
    required this.ticks,
    required this.track,
    required this.tickColor,
    required this.stroke,
  });

  final List<(double, Color)> parts;
  final List<double> ticks;
  final Color track;
  final Color tickColor;
  final double stroke;

  /// Between parts, as a share of the ring.
  static const _gap = 0.008;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    const full = math.pi * 2;
    final gap = parts.length > 1 ? _gap : 0.0;
    var at = 0.0;
    for (final (share, color) in parts) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + at * full,
        math.max(share - gap, 0.004) * full,
        false,
        paint..color = color,
      );
      at += share;
    }
    final r = size.width / 2;
    final centre = size.center(Offset.zero);
    final tick = Paint()
      ..color = tickColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final t in ticks) {
      final a = -math.pi / 2 + t * full;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(centre + d * (r - stroke - 4), centre + d * r, tick);
    }
  }

  @override
  bool shouldRepaint(_SplitPainter old) => true;
}
