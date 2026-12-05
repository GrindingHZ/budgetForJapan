import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/bucket_widgets.dart';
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

/// The words as a label: "Close to limit".
String sentenceCase(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Color statusColor(BoLuiColors c, BucketStatus? s) => switch (s) {
  BucketStatus.over => c.fgNegative,
  BucketStatus.closeToLimit || BucketStatus.short => c.fgWarning,
  BucketStatus.onTrack => c.fgPositive,
  null => c.fgMuted,
};

/// "92%" inside a ring; ">999%" off the scale; null without a target.
String? ringPercent(AppLocalizations l, BucketLine line) {
  final p = line.usedPercent;
  if (p == null) return null;
  if (line.percentOffScale) {
    return l.planUsedPctOver(BucketLine.maxShownPercent);
  }
  return l.planUsedPct(p < 0 ? 0 : p);
}

/// What a bucket row says under its amount: what is left of a Needs or Wants
/// target, or the status (over, short, on track). Null without a target.
String? bucketDetail(
  AppLocalizations l,
  BucketLine line, {
  bool savings = false,
}) {
  final target = line.targetAmount;
  if (target == null) return null;
  if (!savings && line.status != BucketStatus.over) {
    return l.planLeftAmount(Money.rm(target - line.actual));
  }
  // A Savings line over the income already says so in its amount.
  if (savings && line.status == BucketStatus.over) return null;
  final words = statusWords(l, line);
  return words == null ? null : sentenceCase(words);
}

/// The amount of a Savings (leftover) line: Spending above Income shows as
/// "Over by RM X" (BR-BUD-06), the same amount as its status.
String leftoverText(AppLocalizations l, PlanSummary s) => s.spendingOverIncome
    ? l.planOverByAmount(Money.rm(-s.leftover))
    : Money.rm(s.leftover);

final _whole = NumberFormat('#,##0', 'en_US');

/// "RM 2,300": whole ringgit, for small spaces.
String wholeRm(Decimal v) =>
    'RM ${_whole.format(v.round().toBigInt().toInt())}';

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

/// One part of the plan as a small ring: spent against its target with the
/// share inside, the name, the amount and "of RM X target" beneath. Over a Needs or
/// Wants target the ring closes in red; a Savings short of target is amber.
/// Without a target (no income) the ring is track only and the amount alone
/// shows.
class BucketDonut extends StatelessWidget {
  const BucketDonut({
    super.key,
    required this.bucket,
    required this.line,
    this.amount,
  });

  final Bucket bucket;
  final BucketLine line;

  /// Replaces the actual, e.g. what was moved to savings without income.
  final Decimal? amount;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final target = line.targetAmount;
    final value = amount ?? line.actual;
    final savings = bucket == Bucket.savings;
    final tint = switch (line.status) {
      BucketStatus.over => c.fgNegative,
      BucketStatus.closeToLimit || BucketStatus.short => c.fgWarning,
      _ => bucket.color(c),
    };
    final percent = ringPercent(l, line);
    final figures = value < Decimal.zero
        ? l.planOverByAmount(wholeRm(-value))
        : wholeRm(value);
    final ofTarget = value < Decimal.zero || target == null
        ? null
        : l.planOfTarget(wholeRm(target));
    final words = statusWords(l, line);
    return Semantics(
      container: true,
      label: [
        bucket.label(l),
        target == null
            ? Money.rm(value)
            : l.planSpentOfTarget(Money.rm(value), Money.rm(target)),
        ?percent,
        ?words,
      ].join(', '),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonutRing(
              value: value.toDouble(),
              max: target?.toDouble(),
              color: tint,
              overColor: savings ? tint : c.fgNegative,
              size: 52,
              center: percent == null
                  ? null
                  : Text(
                      percent,
                      style: AppText.money(
                        AppText.caption,
                      ).copyWith(color: c.fg),
                    ),
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              bucket.label(l),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.label1.copyWith(color: c.fg),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                figures,
                maxLines: 1,
                style: AppText.money(AppText.label2).copyWith(
                  color: line.status == BucketStatus.over ? c.fgNegative : c.fg,
                ),
              ),
            ),
            if (ofTarget != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ofTarget,
                  maxLines: 1,
                  style: AppText.money(
                    AppText.caption,
                  ).copyWith(color: c.fgMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A bucket is worth showing unless its target is 0% and nothing went in it.
bool bucketShown(BucketLine line, {Decimal? moved}) =>
    line.targetPct > 0 || (moved ?? line.actual) > Decimal.zero;
