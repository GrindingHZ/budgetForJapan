import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Vertical columns for a short time series (months or days), anchored to a
/// recessive baseline. One column is green: [selected] when set, else
/// [emphasis]; the rest are grey. Tap or drag picks a column ([onSelected]).
class ColumnChart extends StatefulWidget {
  const ColumnChart({
    super.key,
    required this.values,
    required this.labels,
    required this.valueLabel,
    this.emphasis,
    this.selected,
    this.onSelected,
    this.height = 120,
    this.labelEvery,
    this.maxColumnWidth = 24,
    this.color,
  }) : assert(labels.length == values.length);

  /// One value per column, ≥ 0.
  final List<double> values;

  /// One x label per column ("Jun", "14"); every one is read out, only some
  /// are drawn (see [labelEvery]).
  final List<String> labels;

  /// The value of column i as text ("RM 1,240.00"); read as
  /// "label: value".
  final String Function(int index) valueLabel;

  /// The column drawn green when nothing is [selected] (this month, today).
  final int? emphasis;

  /// The picked column, drawn green instead of [emphasis].
  final int? selected;
  final ValueChanged<int>? onSelected;

  /// Height of the column area, without the labels.
  final double height;

  /// Draw every nth label from the first column, plus the green column's.
  /// Defaults to all up to 8 columns, else about five labels.
  final int? labelEvery;
  final double maxColumnWidth;

  /// Colour of the green column; defaults to the primary green.
  final Color? color;

  @override
  State<ColumnChart> createState() => _ColumnChartState();
}

class _ColumnChartState extends State<ColumnChart> {
  int? _dragged;

  int get _count => widget.values.length;

  int? get _highlight => widget.selected ?? widget.emphasis;

  int _indexAt(double dx, double width) =>
      (dx / width * _count).floor().clamp(0, _count - 1);

  void _pick(int i) {
    if (i == _dragged && i == widget.selected) return;
    _dragged = i;
    widget.onSelected?.call(i);
  }

  bool _labelShown(int i) {
    final h = _highlight;
    if (i == h) return true;
    final every = widget.labelEvery ?? (_count <= 8 ? 1 : (_count / 5).ceil());
    // The green column's label always shows; a neighbour too close to it
    // gives way.
    if (every > 1 && h != null && (i - h).abs() * 2 < every) return false;
    return i % every == 0;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? DarkSpectrum.gray30 : LightSpectrum.gray20;
    final green = widget.color ?? c.bgPrimary;
    final interactive = widget.onSelected != null;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final slot = _count == 0 ? width : width / _count;
        Widget chart = CustomPaint(
          size: Size(width, widget.height),
          painter: _ColumnPainter(
            values: widget.values,
            highlight: _highlight,
            color: green,
            muted: muted,
            baseline: c.line,
            maxColumnWidth: widget.maxColumnWidth,
          ),
        );
        if (interactive && _count > 0) {
          chart = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _pick(_indexAt(d.localPosition.dx, width)),
            onHorizontalDragStart: (d) =>
                _pick(_indexAt(d.localPosition.dx, width)),
            onHorizontalDragUpdate: (d) =>
                _pick(_indexAt(d.localPosition.dx, width)),
            child: chart,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ExcludeSemantics(child: chart),
                // One node per column for screen readers.
                Positioned.fill(
                  child: Row(
                    children: [
                      for (var i = 0; i < _count; i++)
                        SizedBox(
                          width: slot,
                          child: Semantics(
                            key: Key('column-$i'),
                            container: true,
                            selected: i == _highlight,
                            button: interactive,
                            label:
                                '${widget.labels[i]}: '
                                '${widget.valueLabel(i)}',
                            onTap: interactive
                                ? () => widget.onSelected!(i)
                                : null,
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < _count; i++)
                    SizedBox(
                      width: slot,
                      child: _labelShown(i)
                          ? Text(
                              widget.labels[i],
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.visible,
                              style: AppText.caption.copyWith(
                                color: i == _highlight ? c.fg : c.fgMuted,
                              ),
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ColumnPainter extends CustomPainter {
  _ColumnPainter({
    required this.values,
    required this.highlight,
    required this.color,
    required this.muted,
    required this.baseline,
    required this.maxColumnWidth,
  });

  final List<double> values;
  final int? highlight;
  final Color color;
  final Color muted;
  final Color baseline;
  final double maxColumnWidth;

  static const _radius = Radius.circular(4);
  static const _minGap = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    final base = size.height - 0.5;
    canvas.drawLine(
      Offset(0, base),
      Offset(size.width, base),
      Paint()
        ..color = baseline
        ..strokeWidth = 1,
    );
    if (n == 0) return;
    final top = values.fold<double>(0, math.max);
    if (top <= 0) return;
    final slot = size.width / n;
    final gap = math.max(_minGap, slot * 0.35);
    final w = math.min(slot - gap, maxColumnWidth).clamp(1.0, slot);
    // Room above the tallest column so it never touches the edge.
    final span = size.height - 1 - AppSpace.s4;
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v <= 0) continue;
      // A tiny value still shows as a sliver above the baseline.
      final h = math.max(v / top * span, 2.0);
      final left = i * slot + (slot - w) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(left, size.height - 1 - h, w, h),
          topLeft: _radius,
          topRight: _radius,
        ),
        Paint()..color = i == highlight ? color : muted,
      );
    }
  }

  @override
  bool shouldRepaint(_ColumnPainter old) =>
      !_sameValues(old.values, values) ||
      old.highlight != highlight ||
      old.color != color ||
      old.muted != muted ||
      old.baseline != baseline ||
      old.maxColumnWidth != maxColumnWidth;

  static bool _sameValues(List<double> a, List<double> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
