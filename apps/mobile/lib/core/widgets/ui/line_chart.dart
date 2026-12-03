import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Smooth line chart in the primary colour with a dotted area fill.
/// Drag or long-press to scrub; [onScrub] gets the index, then null.
///
/// [stepped] draws a running total honestly: each value is one slot wide and
/// jumps where it changes, from a zero baseline. [slots] is the length of the
/// whole window (e.g. the days of the month), so the part still to come stays
/// empty.
///
/// A [stepped] chart can also draw [compare], an earlier period's running
/// total on the same slots as a grey dashed step line, and [reference], a
/// level (a limit) as a dashed horizontal line. Both share the y scale.
class LineChart extends StatefulWidget {
  const LineChart({
    super.key,
    required this.values,
    this.height = 160,
    this.color,
    this.onScrub,
    this.stepped = false,
    this.slots,
    this.compare,
    this.reference,
  });

  final List<double> values;
  final double height;
  final Color? color;
  final ValueChanged<int?>? onScrub;
  final bool stepped;
  final int? slots;

  /// [stepped] only: one value per slot from the first, may run past
  /// [values].
  final List<double>? compare;

  /// [stepped] only: a level drawn across the whole width.
  final double? reference;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> {
  int? _index;

  void _scrubAt(double dx, double width) {
    final n = widget.values.length;
    if (width <= 0 || n < (widget.stepped ? 1 : 2)) return;
    final i = widget.stepped
        ? (dx / width * _slots).floor().clamp(0, n - 1)
        : ((dx / width) * (n - 1)).round().clamp(0, n - 1);
    if (i == _index) return;
    setState(() => _index = i);
    widget.onScrub?.call(i);
  }

  int get _slots => math.max(
    math.max(widget.slots ?? 0, widget.values.length),
    widget.compare?.length ?? 0,
  );

  void _end() {
    if (_index == null) return;
    setState(() => _index = null);
    widget.onScrub?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = widget.color ?? c.linePrimary;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final interactive = widget.onScrub != null;
        final paint = CustomPaint(
          size: Size(width, widget.height),
          painter: _ChartPainter(
            values: widget.values,
            color: color,
            guide: c.lineHeavy,
            background: c.bg,
            index: _index,
            stepped: widget.stepped,
            slots: _slots,
            baseline: widget.stepped ? c.line : null,
            compare: widget.stepped ? widget.compare : null,
            reference: widget.stepped ? widget.reference : null,
            compareColor: Theme.of(context).brightness == Brightness.dark
                ? DarkSpectrum.gray50
                : LightSpectrum.gray30,
            referenceColor: c.fgMuted,
          ),
        );
        if (!interactive) return paint;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) => _scrubAt(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _scrubAt(d.localPosition.dx, width),
          onHorizontalDragEnd: (_) => _end(),
          onHorizontalDragCancel: _end,
          onLongPressStart: (d) => _scrubAt(d.localPosition.dx, width),
          onLongPressMoveUpdate: (d) => _scrubAt(d.localPosition.dx, width),
          onLongPressEnd: (_) => _end(),
          child: paint,
        );
      },
    );
  }
}

/// A small trend line for list rows; no fill, no interaction.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    this.width = 64,
    this.height = 24,
    this.color,
  });

  final List<double> values;
  final double width;
  final double height;

  /// Defaults to positive green when the last value ≥ the first, else red.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final up = values.length < 2 || values.last >= values.first;
    return CustomPaint(
      size: Size(width, height),
      painter: _ChartPainter(
        values: values,
        color: color ?? (up ? c.fgPositive : c.fgNegative),
        strokeWidth: 1.5,
        fill: false,
        endDot: false,
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.values,
    required this.color,
    this.guide,
    this.background,
    this.index,
    this.strokeWidth = 2,
    this.fill = true,
    this.endDot = true,
    this.stepped = false,
    this.slots = 0,
    this.baseline,
    this.compare,
    this.reference,
    this.compareColor,
    this.referenceColor,
  });

  final List<double> values;
  final Color color;
  final Color? guide;
  final Color? background;
  final int? index;
  final double strokeWidth;
  final bool fill;
  final bool endDot;
  final bool stepped;
  final int slots;
  final Color? baseline;
  final List<double>? compare;
  final double? reference;
  final Color? compareColor;
  final Color? referenceColor;

  double get _pad => strokeWidth + (endDot ? 4 : 0);

  double _y(double v, double hi, Size size) {
    final h = size.height - _pad * 2;
    return _pad + h - (hi <= 0 ? 0 : v / hi * h);
  }

  /// The step line: up at the start of each slot, flat across it. Returns the
  /// path and the end of each value's step.
  (Path, List<Offset>) _steps(List<double> series, double hi, Size size) {
    final w = size.width / slots;
    final base = _y(0, hi, size);
    final path = Path()..moveTo(0, base);
    final ends = <Offset>[];
    for (var i = 0; i < series.length; i++) {
      final y = _y(series[i], hi, size);
      path
        ..lineTo(i * w, y)
        ..lineTo((i + 1) * w, y);
      ends.add(Offset((i + 1) * w, y));
    }
    return (path, ends);
  }

  /// The top of the stepped scale: every series and the reference fit.
  double get _steppedHi => [
    ...values,
    ...?compare,
    ?reference,
  ].fold<double>(0, math.max);

  static void _dashed(
    Canvas canvas,
    Path path,
    Paint paint, {
    double on = 4,
    double off = 4,
  }) {
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += on + off) {
        canvas.drawPath(m.extractPath(d, math.min(d + on, m.length)), paint);
      }
    }
  }

  List<Offset> _points(Size size) {
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    final pad = strokeWidth + (endDot ? 4 : 0);
    final h = size.height - pad * 2;
    final step = size.width / (values.length - 1);
    return [
      for (var i = 0; i < values.length; i++)
        Offset(i * step, pad + h - (values[i] - lo) / span * h),
    ];
  }

  // Monotone cubic (Fritsch–Carlson): smooth without overshooting the data.
  static Path _smooth(List<Offset> p) {
    final n = p.length;
    final path = Path()..moveTo(p[0].dx, p[0].dy);
    if (n == 2) return path..lineTo(p[1].dx, p[1].dy);
    final d = [
      for (var i = 0; i < n - 1; i++)
        (p[i + 1].dy - p[i].dy) / (p[i + 1].dx - p[i].dx),
    ];
    final m = List<double>.filled(n, 0);
    m[0] = d[0];
    m[n - 1] = d[n - 2];
    for (var i = 1; i < n - 1; i++) {
      m[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2;
    }
    for (var i = 0; i < n - 1; i++) {
      if (d[i] == 0) {
        m[i] = 0;
        m[i + 1] = 0;
        continue;
      }
      final a = m[i] / d[i];
      final b = m[i + 1] / d[i];
      final s = a * a + b * b;
      if (s > 9) {
        final t = 3 / math.sqrt(s);
        m[i] = t * a * d[i];
        m[i + 1] = t * b * d[i];
      }
    }
    for (var i = 0; i < n - 1; i++) {
      final dx = (p[i + 1].dx - p[i].dx) / 3;
      path.cubicTo(
        p[i].dx + dx,
        p[i].dy + m[i] * dx,
        p[i + 1].dx - dx,
        p[i + 1].dy - m[i + 1] * dx,
        p[i + 1].dx,
        p[i + 1].dy,
      );
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < (stepped ? 1 : 2)) return;
    final List<Offset> pts;
    final Path line;
    if (stepped) {
      (line, pts) = _steps(values, _steppedHi, size);
    } else {
      pts = _points(size);
      line = _smooth(pts);
    }
    final base = baseline;
    if (base != null) {
      final y = size.height - _pad;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = base
          ..strokeWidth = 1,
      );
    }
    final ref = reference;
    if (ref != null && stepped) {
      final y = _y(ref, _steppedHi, size);
      _dashed(
        canvas,
        Path()
          ..moveTo(0, y)
          ..lineTo(size.width, y),
        Paint()
          ..color = referenceColor ?? color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
        on: 2,
        off: 3,
      );
    }
    final earlier = compare;
    if (earlier != null && earlier.isNotEmpty && stepped) {
      _dashed(
        canvas,
        _steps(earlier, _steppedHi, size).$1,
        Paint()
          ..color = compareColor ?? color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (fill) {
      final right = stepped ? pts.last.dx : size.width;
      final bottom = stepped ? size.height - _pad : size.height;
      final area = Path.from(line)
        ..lineTo(right, bottom)
        ..lineTo(0, bottom)
        ..close();
      final dots = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size);
      canvas.save();
      canvas.clipPath(area);
      const gap = 6.0;
      for (var y = gap / 2; y < size.height; y += gap) {
        for (var x = gap / 2; x < size.width; x += gap) {
          canvas.drawCircle(Offset(x, y), 0.9, dots);
        }
      }
      canvas.restore();
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final at = index;
    if (at != null) {
      final x = pts[at].dx;
      final dash = Paint()
        ..color = guide ?? color
        ..strokeWidth = 1;
      for (var y = 0.0; y < size.height; y += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 2, size.height)),
          dash,
        );
      }
    }
    if (endDot || at != null) {
      final p = pts[at ?? pts.length - 1];
      canvas.drawCircle(p, 6, Paint()..color = background ?? Colors.white);
      canvas.drawCircle(p, 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.values != values ||
      old.color != color ||
      old.index != index ||
      old.guide != guide ||
      old.background != background ||
      old.stepped != stepped ||
      old.slots != slots ||
      old.baseline != baseline ||
      old.compare != compare ||
      old.reference != reference ||
      old.compareColor != compareColor ||
      old.referenceColor != referenceColor;
}
