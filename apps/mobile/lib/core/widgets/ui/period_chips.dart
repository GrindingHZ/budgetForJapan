import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Chart period selector ("1W 1M 3M 1Y"): evenly spread, the selected one a
/// primary-tinted pill.
class PeriodChips<T> extends StatelessWidget {
  const PeriodChips({
    super.key,
    required this.periods,
    required this.selected,
    required this.onChanged,
  });

  /// Value → short label, in display order.
  final Map<T, String> periods;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final MapEntry(key: value, value: label) in periods.entries)
          Semantics(
            selected: value == selected,
            button: true,
            child: Material(
              color: value == selected ? c.bgPrimaryWash : Colors.transparent,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onChanged(value),
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: AppSpace.s48,
                    minHeight: AppSpace.s32,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    style: AppText.label1.copyWith(
                      color: value == selected ? c.fgPrimary : c.fgMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
