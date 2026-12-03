import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// A rounded track with a fill against a whole ([max]), and an optional
/// [target] tick. Over the whole the fill stops at the end; colour it
/// [BoLuiColors.bgNegative] to say so.
class MeterBar extends StatelessWidget {
  const MeterBar({
    super.key,
    required this.value,
    required this.max,
    this.target,
    this.color,
    this.trackColor,
    this.height = 8,
    this.semanticLabel,
  });

  final double value;

  /// The whole the track stands for, > 0.
  final double max;

  /// Where the target tick sits, in the units of [max].
  final double? target;

  /// Fill; defaults to the primary green.
  final Color? color;

  /// Track; defaults to [BoLuiColors.bgSecondary].
  final Color? trackColor;
  final double height;

  /// Read instead of the bar, e.g. "Needs: RM 820 of RM 1,500".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    final tick = target == null || max <= 0
        ? null
        : (target! / max).clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      container: semanticLabel != null,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fraction),
        duration: AppMotion.moderate3,
        curve: AppMotion.global,
        builder: (context, f, _) => CustomPaint(
          size: Size(double.infinity, height + (tick == null ? 0 : 6)),
          painter: _MeterPainter(
            fraction: f,
            tick: tick,
            barHeight: height,
            fill: color ?? c.bgPrimary,
            track: trackColor ?? c.bgSecondary,
            tickColor: c.fg,
          ),
        ),
      ),
    );
  }
}

class _MeterPainter extends CustomPainter {
  _MeterPainter({
    required this.fraction,
    required this.tick,
    required this.barHeight,
    required this.fill,
    required this.track,
    required this.tickColor,
  });

  final double fraction;
  final double? tick;
  final double barHeight;
  final Color fill;
  final Color track;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - barHeight) / 2;
    final r = Radius.circular(barHeight / 2);
    final bar = Rect.fromLTWH(0, top, size.width, barHeight);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, r), Paint()..color = track);
    if (fraction > 0) {
      // Never narrower than its own round ends.
      final w = math.max(size.width * fraction, barHeight);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, top, w, barHeight), r),
        Paint()..color = fill,
      );
    }
    _drawTick(canvas, size, tick, tickColor);
  }

  @override
  bool shouldRepaint(_MeterPainter old) =>
      old.fraction != fraction ||
      old.tick != tick ||
      old.barHeight != barHeight ||
      old.fill != fill ||
      old.track != track ||
      old.tickColor != tickColor;
}

/// One part of a [SegmentedBar].
class BarSegment {
  const BarSegment({required this.value, required this.color, this.label});

  final double value;
  final Color color;

  /// Read out, e.g. "Needs RM 1,200".
  final String? label;
}

/// One whole split into up to six parts, 2 px apart, with round outer ends
/// and optional target ticks. When the parts add up to less than [total] the
/// rest is track.
class SegmentedBar extends StatelessWidget {
  const SegmentedBar({
    super.key,
    required this.segments,
    this.total,
    this.targets = const [],
    this.trackColor,
    this.height = 12,
    this.semanticLabel,
  });

  final List<BarSegment> segments;

  /// The whole; defaults to the sum of the parts.
  final double? total;

  /// Tick positions from the start, in the units of the parts (e.g. the
  /// Needs and Needs + Wants targets).
  final List<double> targets;
  final Color? trackColor;
  final double height;

  /// Read instead of the joined segment labels.
  final String? semanticLabel;

  static const gap = 2.0;

  @override
  Widget build(BuildContext context) {
    assert(segments.length <= 6, 'A SegmentedBar holds up to six parts.');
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
        size: Size(double.infinity, height + (targets.isEmpty ? 0 : 6)),
        painter: _SegmentPainter(
          parts: [
            for (final s in segments)
              if (s.value > 0) (s.value, s.color),
            if (whole > sum) (whole - sum, trackColor ?? c.bgSecondary),
          ],
          whole: whole,
          ticks: [
            if (whole > 0)
              for (final t in targets) (t / whole).clamp(0.0, 1.0),
          ],
          barHeight: height,
          tickColor: c.fg,
          empty: trackColor ?? c.bgSecondary,
        ),
      ),
    );
  }
}

class _SegmentPainter extends CustomPainter {
  _SegmentPainter({
    required this.parts,
    required this.whole,
    required this.ticks,
    required this.barHeight,
    required this.tickColor,
    required this.empty,
  });

  final List<(double, Color)> parts;
  final double whole;
  final List<double> ticks;
  final double barHeight;
  final Color tickColor;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - barHeight) / 2;
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, top, size.width, barHeight),
      Radius.circular(barHeight / 2),
    );
    if (parts.isEmpty || whole <= 0) {
      canvas.drawRRect(bar, Paint()..color = empty);
    } else {
      canvas.save();
      canvas.clipRRect(bar);
      final room = size.width - SegmentedBar.gap * (parts.length - 1);
      // Tiny parts keep 2 px so they stay visible; the others give way.
      final widths = [
        for (final p in parts) math.max(p.$1 / whole * room, 2.0),
      ];
      final extra = widths.fold<double>(0, (s, w) => s + w) - room;
      if (extra > 0) {
        final big = widths.where((w) => w > 2).fold<double>(0, (s, w) => s + w);
        for (var i = 0; i < widths.length; i++) {
          if (widths[i] > 2) widths[i] -= extra * widths[i] / big;
        }
      }
      var x = 0.0;
      for (var i = 0; i < parts.length; i++) {
        canvas.drawRect(
          Rect.fromLTWH(x, top, widths[i], barHeight),
          Paint()..color = parts[i].$2,
        );
        x += widths[i] + SegmentedBar.gap;
      }
      canvas.restore();
    }
    for (final t in ticks) {
      _drawTick(canvas, size, t, tickColor);
    }
  }

  @override
  bool shouldRepaint(_SegmentPainter old) => true;
}

void _drawTick(Canvas canvas, Size size, double? at, Color color) {
  if (at == null) return;
  const w = 2.0;
  final x = (size.width * at).clamp(w / 2, size.width - w / 2);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x - w / 2, 0, w, size.height),
      const Radius.circular(1),
    ),
    Paint()..color = color,
  );
}
