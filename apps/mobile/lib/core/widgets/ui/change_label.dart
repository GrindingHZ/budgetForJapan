import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/tokens.dart';

/// A change as a coloured arrow percentage, the end line of a stats row:
/// ↗ 12 % or ↘ 12 %. Green when the change is good, red when bad, muted and
/// without an arrow at 0 %. Spending going down is good: `upIsGood: false`.
class ChangeLabel extends StatelessWidget {
  const ChangeLabel({
    super.key,
    required this.percent,
    required this.up,
    this.upIsGood = false,
    this.semanticLabel,
    this.style,
  });

  /// Size of the change, ≥ 0, already rounded.
  final int percent;
  final bool up;
  final bool upIsGood;

  /// Read instead of the arrow and number, e.g. "12% less than September".
  final String? semanticLabel;

  /// Defaults to [AppText.label1] with tabular figures.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final flat = percent == 0;
    final color = flat
        ? c.fgMuted
        : up == upIsGood
        ? c.fgPositive
        : c.fgNegative;
    final text = AppText.money(style ?? AppText.label1).copyWith(color: color);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!flat) ...[
            Icon(
              up
                  ? PhosphorIconsBold.arrowUpRight
                  : PhosphorIconsBold.arrowDownRight,
              size: (text.fontSize ?? 14) - 2,
              color: color,
            ),
            const SizedBox(width: AppSpace.s2),
          ],
          Text('$percent%', style: text),
        ],
      ),
    );
  }
}
