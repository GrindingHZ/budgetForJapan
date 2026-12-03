import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Pill tabs: the selected segment is an inverse (black) pill that slides to
/// the segment the user picks.
class SegmentedTabs<T> extends StatefulWidget {
  const SegmentedTabs({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  /// Value → label, in display order.
  final Map<T, String> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Smaller pills in label type, for a switch inside a header.
  final bool compact;

  @override
  State<SegmentedTabs<T>> createState() => _SegmentedTabsState<T>();
}

class _SegmentedTabsState<T> extends State<SegmentedTabs<T>> {
  final _stack = GlobalKey();
  final _keys = <T, GlobalKey>{};
  Rect? _pill;

  /// False until the pill has a place: the first one appears without sliding.
  bool _placed = false;

  GlobalKey _keyFor(T value) => _keys.putIfAbsent(value, GlobalKey.new);

  void _measure() {
    if (!mounted) return;
    final stack = _stack.currentContext?.findRenderObject() as RenderBox?;
    final box =
        _keys[widget.selected]?.currentContext?.findRenderObject()
            as RenderBox?;
    if (stack == null || box == null || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero, ancestor: stack) & box.size;
    if (rect == _pill) return;
    setState(() {
      _placed = _pill != null;
      _pill = rect;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final pill = _pill;
    final duration = _placed && !MediaQuery.disableAnimationsOf(context)
        ? AppMotion.moderate3
        : Duration.zero;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Stack(
        key: _stack,
        children: [
          if (pill != null)
            AnimatedPositioned(
              duration: duration,
              curve: Curves.easeOutCubic,
              left: pill.left,
              top: pill.top,
              width: pill.width,
              height: pill.height,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: c.bgInverse,
                ),
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final MapEntry(key: value, value: label)
                  in widget.segments.entries)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.s4),
                  child: _Segment(
                    key: _keyFor(value),
                    label: label,
                    selected: value == widget.selected,
                    // Before the pill is measured, the segment paints its own.
                    fill: pill == null && value == widget.selected,
                    duration: duration,
                    compact: widget.compact,
                    onTap: () => widget.onChanged(value),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.label,
    required this.selected,
    required this.fill,
    required this.duration,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final bool fill;
  final Duration duration;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: fill ? c.bgInverse : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // The sliding pill is the feedback; a ripple would smear it.
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpace.s12 : AppSpace.s16,
              vertical: compact ? AppSpace.s6 : AppSpace.s8,
            ),
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: Curves.easeOutCubic,
              style: (compact ? AppText.label1 : AppText.headline).copyWith(
                color: selected ? c.fgInverse : c.fg,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}
