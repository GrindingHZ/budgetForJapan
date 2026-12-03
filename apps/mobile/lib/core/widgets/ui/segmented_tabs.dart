import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Pill tabs: the selected segment is an inverse (black) pill.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  /// Value → label, in display order.
  final Map<T, String> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry(key: value, value: label) in segments.entries)
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.s4),
              child: Semantics(
                selected: value == selected,
                button: true,
                child: Material(
                  color: Colors.transparent,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onChanged(value),
                    child: AnimatedContainer(
                      duration: AppMotion.moderate1,
                      curve: AppMotion.global,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s16,
                        vertical: AppSpace.s8,
                      ),
                      decoration: ShapeDecoration(
                        shape: const StadiumBorder(),
                        color: value == selected
                            ? c.bgInverse
                            : Colors.transparent,
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.moderate1,
                        style: AppText.headline.copyWith(
                          color: value == selected ? c.fgInverse : c.fg,
                        ),
                        child: Text(label),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
