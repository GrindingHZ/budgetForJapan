import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/rules/month_spending.dart';

/// A Coinbase stats row: label and muted context on the left (the context is
/// never cut), value and an optional change on the right.
class StatRow extends StatelessWidget {
  const StatRow({
    super.key,
    required this.label,
    this.detail,
    this.value,
    this.change,
    this.onTap,
  });

  final String label;
  final String? detail;
  final String? value;
  final Widget? change;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.headline.copyWith(color: c.fg)),
                if (detail != null) ...[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    detail!,
                    style: AppText.money(
                      AppText.label2,
                    ).copyWith(color: c.fgMuted),
                  ),
                ],
              ],
            ),
          ),
          if (value != null || change != null) ...[
            const SizedBox(width: AppSpace.s16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (value != null)
                  Text(
                    value!,
                    style: AppText.money(
                      AppText.headline,
                    ).copyWith(color: c.fg),
                  ),
                if (change != null) ...[
                  const SizedBox(height: AppSpace.s2),
                  change!,
                ],
              ],
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(width: AppSpace.s8),
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s2),
              child: Icon(
                PhosphorIconsRegular.caretRight,
                size: AppSize.iconS + 4,
                color: c.fgMuted,
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// "October", or "October 2025" outside the current year.
String monthName(YearMonth m, YearMonth current) => DateFormat(
  m.year == current.year ? 'MMMM' : 'MMMM yyyy',
  'en_US',
).format(DateTime.utc(m.year, m.month));

/// The change of [now] against [before] as a green or red arrow percentage
/// (less spending is green), or null with nothing to compare.
Widget? spendChangeLabel(
  BuildContext context,
  Decimal now,
  Decimal before,
  String beforeMonth, {
  TextStyle? style,
}) {
  final l = context.l10n;
  final change = SpendChange.of(now, before);
  if (change == null) return null;
  final pct = '${change.percent}%';
  return ChangeLabel(
    percent: change.percent,
    up: change.up,
    style: style,
    semanticLabel: change.flat
        ? l.insightsSameAs(beforeMonth)
        : change.up
        ? l.insightsPercentMore(pct, beforeMonth)
        : l.insightsPercentLess(pct, beforeMonth),
  );
}

/// The delta line of a spending header: "RM 120.00 (5%) less than September".
String? spendDeltaText(
  AppLocalizations l,
  Decimal now,
  Decimal before,
  String beforeMonth,
) {
  final change = SpendChange.of(now, before);
  if (change == null) return null;
  if (change.flat) return l.insightsSameAs(beforeMonth);
  final amount = Money.rm(change.difference.abs());
  final pct = '${change.percent}%';
  return change.up
      ? l.insightsMoreThan(amount, pct, beforeMonth)
      : l.insightsLessThan(amount, pct, beforeMonth);
}
