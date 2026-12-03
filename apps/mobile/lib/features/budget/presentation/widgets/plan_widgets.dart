import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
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

/// The words as a pill label: "Close to limit".
String sentenceCase(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Color statusColor(BoLuiColors c, BucketStatus? s) => switch (s) {
  BucketStatus.over => c.fgNegative,
  BucketStatus.closeToLimit || BucketStatus.short => c.fgWarning,
  BucketStatus.onTrack => c.fgPositive,
  null => c.fgMuted,
};

StatusTone statusTone(BucketStatus? s) => switch (s) {
  BucketStatus.over => StatusTone.negative,
  BucketStatus.closeToLimit || BucketStatus.short => StatusTone.warning,
  BucketStatus.onTrack => StatusTone.positive,
  null => StatusTone.neutral,
};

/// "92%", or "–" when there is no percentage (BR-BUD-09). Off the scale
/// (a small early income): "More than your income" or ">999%".
String percentText(AppLocalizations l, BucketLine line) {
  final p = line.usedPercent;
  if (p == null) return l.planNoPercent;
  if (line.percentOffScale) {
    return line.moreThanIncome
        ? l.planMoreThanIncome
        : l.planUsedPctOver(BucketLine.maxShownPercent);
  }
  return l.planUsedPct(p < 0 ? 0 : p);
}

/// A bucket's meter: the actual against its target. Over the target the
/// whole stretches to the actual and a tick marks where the target was.
typedef BucketMeter = ({double value, double max, double? target});

/// Null without a target (Income 0, BR-BUD-09).
BucketMeter? meterOf(BucketLine line) {
  final target = line.targetAmount?.toDouble();
  if (target == null) return null;
  final value = line.actual.toDouble().clamp(0.0, double.infinity);
  if (target <= 0) {
    return (value: value, max: value <= 0 ? 1 : value, target: null);
  }
  return value > target
      ? (value: value, max: value, target: target)
      : (value: value, max: target, target: null);
}

/// "RM 80.00 left" under a Needs or Wants target; null when over it, for
/// Savings, or without a target.
String? leftWords(AppLocalizations l, BucketLine line, {bool savings = false}) {
  final target = line.targetAmount;
  if (savings || target == null || line.status == BucketStatus.over) {
    return null;
  }
  return l.planLeftAmount(Money.rm(target - line.actual));
}

/// The amount of a Savings (leftover) line: Spending above Income shows as
/// "Over by RM X" (BR-BUD-06), the same amount as its status.
String leftoverText(AppLocalizations l, PlanSummary s) => s.spendingOverIncome
    ? l.planOverByAmount(Money.rm(-s.leftover))
    : Money.rm(s.leftover);

/// The icon of a default category; custom ones follow what they work like.
IconData categoryIcon(Category? c) =>
    switch (c?.canonicalId ?? (c?.isDefault == true ? c?.id : null)) {
      'food' => PhosphorIconsRegular.forkKnife,
      'groceries' => PhosphorIconsRegular.shoppingCart,
      'transport' => PhosphorIconsRegular.car,
      'bills' => PhosphorIconsRegular.receipt,
      'shopping' => PhosphorIconsRegular.shoppingBag,
      'savings' => PhosphorIconsRegular.piggyBank,
      'income' => PhosphorIconsRegular.coins,
      'refund' => PhosphorIconsRegular.arrowCounterClockwise,
      _ when c == null => PhosphorIconsRegular.question,
      _ => PhosphorIconsRegular.tag,
    };

/// A list cell with a meter under the title: media, title and value on
/// the first line, the bar, then a caption line and an optional pill.
class ProgressCell extends StatelessWidget {
  const ProgressCell({
    super.key,
    required this.media,
    required this.title,
    required this.value,
    this.meter,
    required this.color,
    this.valueKey,
    this.subtitle,
    this.valueDetail,
    this.detail,
    this.detailKey,
    this.detailColor,
    this.pill,
    this.footnote,
    this.onTap,
    this.chevron = false,
  });

  final Widget media;
  final String title;
  final String value;
  final Key? valueKey;

  /// Muted second line: left under the title, right under the value.
  final String? subtitle;
  final String? valueDetail;

  /// Null hides the bar (no target yet).
  final BucketMeter? meter;
  final Color color;

  /// Caption under the bar ("92%", "Target 50%").
  final String? detail;
  final Key? detailKey;
  final Color? detailColor;

  /// At the end of the caption line, usually a [StatusPill].
  final Widget? pill;
  final Widget? footnote;
  final VoidCallback? onTap;

  /// Ends the row with a caret: it opens something.
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          media,
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headline.copyWith(color: c.fg),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Text(
                      value,
                      key: valueKey,
                      style: AppText.money(
                        AppText.headline,
                      ).copyWith(color: c.fg),
                    ),
                  ],
                ),
                if (subtitle != null || valueDetail != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          subtitle ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label2.copyWith(color: c.fgMuted),
                        ),
                      ),
                      if (valueDetail != null)
                        Text(
                          valueDetail!,
                          style: AppText.money(
                            AppText.label2,
                          ).copyWith(color: c.fgMuted),
                        ),
                    ],
                  ),
                if (meter case final m?) ...[
                  const SizedBox(height: AppSpace.s8),
                  MeterBar(
                    value: m.value,
                    max: m.max,
                    target: m.target,
                    color: color,
                    height: AppSpace.s6,
                  ),
                ],
                if (detail != null || pill != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  Row(
                    children: [
                      if (detail != null)
                        Expanded(
                          child: Text(
                            detail!,
                            key: detailKey,
                            style: AppText.money(
                              AppText.label2,
                            ).copyWith(color: detailColor ?? c.fgMuted),
                          ),
                        )
                      else
                        const Spacer(),
                      if (pill != null) ...[
                        const SizedBox(width: AppSpace.s8),
                        pill!,
                      ],
                    ],
                  ),
                ],
                if (footnote != null) ...[
                  const SizedBox(height: AppSpace.s4),
                  footnote!,
                ],
              ],
            ),
          ),
          if (chevron) ...[
            const SizedBox(width: AppSpace.s8),
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s2),
              child: Icon(
                PhosphorIconsRegular.caretRight,
                size: AppSize.iconS,
                color: c.fgMuted,
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return body;
    return InkWell(onTap: onTap, child: body);
  }
}

/// A bucket is worth a row unless its target is 0% and nothing went in it:
/// then the row says nothing.
bool bucketShown(BucketLine line, {Decimal? moved}) =>
    line.targetPct > 0 || (moved ?? line.actual) > Decimal.zero;
