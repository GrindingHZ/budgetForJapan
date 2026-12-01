import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../domain/rules/plan_calculator.dart';

/// The status words of BR-BUD-08 ("on track", "close to limit", "over by RM
/// 200", "short by RM 50"). Null when there is no status (Income 0, BR-BUD-09).
String? statusWords(AppLocalizations l, BucketLine line) =>
    switch (line.status) {
      null => null,
      BucketStatus.onTrack => l.statusOnTrack,
      BucketStatus.closeToLimit => l.statusClose,
      BucketStatus.over => l.statusOverBy(Money.rm(line.difference!)),
      BucketStatus.short => l.statusShortBy(Money.rm(line.difference!)),
    };

Color statusColor(BoLuiColors c, BucketStatus? s) => switch (s) {
  BucketStatus.over => c.danger,
  BucketStatus.closeToLimit || BucketStatus.short => c.warn,
  BucketStatus.onTrack => c.received,
  null => c.muted,
};

/// "92%" or "–" when there is no percentage (BR-BUD-09).
String percentText(AppLocalizations l, BucketLine line) {
  final p = line.usedPercent;
  if (p == null) return l.planNoPercent;
  return l.planUsedPct(p < 0 ? 0 : p);
}

/// The bar fill: used ÷ target, 0…1.
double barValue(BucketLine line) {
  final p = line.usedPercent;
  if (p == null) return 0;
  return (p.clamp(0, 100)) / 100;
}

/// The amount of a Savings (leftover) line: negative shows as "Over by RM X"
/// (BR-BUD-06).
String leftoverText(AppLocalizations l, Decimal leftover) =>
    leftover < Decimal.zero
    ? l.planOverByAmount(Money.rm(-leftover))
    : Money.rm(leftover);

/// One horizontal bar with its name, amount and status words (Home card,
/// ui-direction.md).
class PlanBar extends StatelessWidget {
  const PlanBar({
    super.key,
    required this.name,
    required this.amount,
    required this.line,
    required this.color,
  });

  final String name;
  final String amount;
  final BucketLine line;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final words = statusWords(l, line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: BoLuiType.label)),
            Text(
              amount,
              style: BoLuiType.label.copyWith(fontFeatures: BoLuiType.tabular),
            ),
          ],
        ),
        const SizedBox(height: BoLuiSpace.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: barValue(line),
            minHeight: 8,
            color: line.status == BucketStatus.over ? c.danger : color,
            backgroundColor: c.surfaceVariant,
          ),
        ),
        const SizedBox(height: BoLuiSpace.xs),
        Text(
          [percentText(l, line), ?words].join(' · '),
          style: BoLuiType.caption.copyWith(color: statusColor(c, line.status)),
        ),
      ],
    );
  }
}
