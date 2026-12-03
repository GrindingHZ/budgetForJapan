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

/// Above this a percentage of the target says nothing (a tiny early income).
const maxShownPercent = 999;

/// "92%", ">999%", or "–" when there is no percentage (BR-BUD-09).
String percentText(AppLocalizations l, BucketLine line) {
  final p = line.usedPercent;
  if (p == null) return l.planNoPercent;
  if (p > maxShownPercent) return l.planUsedPctOver(maxShownPercent);
  return l.planUsedPct(p < 0 ? 0 : p);
}

/// The Savings (leftover) status. When spending is above income the amount
/// already reads "Over by RM X", so the pill says the same thing instead of
/// a second, different "short by" number.
(String?, BucketStatus?) savingsStatus(
  AppLocalizations l,
  BucketLine savings,
  Decimal leftover,
) => leftover < Decimal.zero
    ? (l.planOverIncome, BucketStatus.over)
    : (statusWords(l, savings), savings.status);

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

/// A slim rounded progress bar.
class SlimBar extends StatelessWidget {
  const SlimBar({super.key, required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: AppSpace.s6,
      color: color,
      backgroundColor: context.colors.bgAlternate,
    ),
  );
}

/// A list cell with a progress bar under the title: media, title and value on
/// the first line, the bar, then a caption line and an optional pill.
class ProgressCell extends StatelessWidget {
  const ProgressCell({
    super.key,
    required this.media,
    required this.title,
    required this.value,
    this.progress,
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
  });

  final Widget media;
  final String title;
  final String value;
  final Key? valueKey;

  /// Muted second line: left under the title, right under the value.
  final String? subtitle;
  final String? valueDetail;

  /// Null hides the bar (no target yet).
  final double? progress;
  final Color color;

  /// Caption under the bar ("92%", "Target 50%").
  final String? detail;
  final Key? detailKey;
  final Color? detailColor;

  /// At the end of the caption line, usually a [StatusPill].
  final Widget? pill;
  final Widget? footnote;
  final VoidCallback? onTap;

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
                if (progress != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  SlimBar(value: progress!, color: color),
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
        ],
      ),
    );
    if (onTap == null) return body;
    return InkWell(onTap: onTap, child: body);
  }
}
