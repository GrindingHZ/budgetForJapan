import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Smooth line chart in the primary colour with a dotted area fill.
/// Drag or long-press to scrub; [onScrub] gets the index, then null.
class LineChart extends StatefulWidget {
  const LineChart({
    super.key,
    required this.values,
    this.height = 160,
    this.color,
    this.onScrub,
  });

  final List<double> values;
  final double height;
  final Color? color;
  final ValueChanged<int?>? onScrub;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> {
  int? _index;

  void _scrubAt(double dx, double width) {
    final n = widget.values.length;
    if (n < 2 || width <= 0) return;
    final i = ((dx / width) * (n - 1)).round().clamp(0, n - 1);
    if (i == _index) return;
    setState(() => _index = i);
    widget.onScrub?.call(i);
  }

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
  });

  final List<double> values;
  final Color color;
  final Color? guide;
  final Color? background;
  final int? index;
  final double strokeWidth;
  final bool fill;
  final bool endDot;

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
    if (values.length < 2) return;
    final pts = _points(size);
    final line = _smooth(pts);
    if (fill) {
      final area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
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
      old.background != background;
}
