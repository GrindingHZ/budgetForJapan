import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/plan_targets.dart';
import '../../domain/rules/plan_calculator.dart';
import '../providers/plan_providers.dart';
import '../widgets/edit_targets_sheet.dart';
import '../widgets/plan_widgets.dart';

/// Plan (50/30/20, spec 6 and 10.1): month switcher, income headline with the
/// pace, how the income splits, Spending and the uncategorized line with
/// Categorise, the three buckets with bars and status pills, and the
/// categories of each bucket. Edit targets opens a sheet.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final month = ref.watch(planMonthProvider);
    final current = ref.watch(currentMonthProvider);
    final summary = ref.watch(planSummaryProvider(month));
    final controller = ref.read(planMonthProvider.notifier);
    final canNext = MonthNav.next(month, current) != null;
    final label = MonthNav.label(month);

    return Scaffold(
      // Text is typed in sheets, which lift themselves over the keyboard.
      resizeToAvoidBottomInset: false,
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.s8,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.planTitle,
                        style: AppText.title1.copyWith(color: c.fg),
                      ),
                    ),
                  ),
                  TopBarIcon(
                    key: const Key('plan-edit-targets'),
                    icon: PhosphorIconsRegular.slidersHorizontal,
                    tooltip: l.editTargets,
                    onPressed: () => _editTargets(context, ref),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter - AppSpace.s4,
                AppSpace.s8,
                AppSpace.gutter - AppSpace.s4,
                0,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    key: const Key('plan-month-prev'),
                    icon: PhosphorIconsRegular.caretLeft,
                    tooltip: l.previousMonth,
                    onPressed: controller.previous,
                  ),
                  Expanded(
                    child: Text(
                      month == current ? l.planMonthSoFar(label) : label,
                      key: const Key('plan-month'),
                      textAlign: TextAlign.center,
                      style: AppText.headline.copyWith(color: c.fg),
                    ),
                  ),
                  CircleIconButton(
                    key: const Key('plan-month-next'),
                    icon: PhosphorIconsRegular.caretRight,
                    tooltip: l.nextMonth,
                    onPressed: canNext ? controller.next : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: summary.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => EmptyState(
                  icon: PhosphorIconsRegular.warningCircle,
                  title: l.loadFailed,
                ),
                data: (s) => _PlanBody(summary: s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editTargets(BuildContext context, WidgetRef ref) async {
    final initial = ref.read(planTargetsProvider).value ?? PlanTargets.defaults;
    final next = await EditTargetsSheet.show(context, initial: initial);
    if (next == null || next == initial) return;
    await ref.read(savePlanTargetsProvider)(next);
    if (!context.mounted) return;
    showToast(
      context,
      context.l10n.targetsSaved,
      icon: PhosphorIconsFill.checkCircle,
    );
  }
}

/// Opens Activity with the uncategorized payments of [month] (TR-ARC-04: only
/// through the router).
void openUncategorized(BuildContext context, WidgetRef ref, YearMonth month) {
  context.go(
    Routes.activityUncategorized(
      month.year,
      month.month,
      ref.read(clockProvider).nowMs(),
    ),
  );
}

class _PlanBody extends ConsumerStatefulWidget {
  const _PlanBody({required this.summary});

  final PlanSummary summary;

  @override
  ConsumerState<_PlanBody> createState() => _PlanBodyState();
}

class _PlanBodyState extends ConsumerState<_PlanBody> {
  Bucket _bucket = Bucket.needs;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final s = widget.summary;
    const gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);

    final income = s.hasIncome;
    // Nothing spent yet: no Needs/Wants/Savings switch over an empty list.
    final spend = ref.watch(planCategorySpendProvider(s.month));
    final anyCategory = spend?.values.any((e) => e.isNotEmpty) ?? false;

    Widget bucket(
      Bucket b,
      BucketLine line, {
      required String amount,
      String? name,
      Widget? footnote,
      (String?, BucketStatus?)? status,
    }) {
      final (words, tone) = status ?? (statusWords(l, line), line.status);
      final target = line.targetAmount;
      // Without income there is no target: amounts only, no bar or status.
      return ProgressCell(
        key: Key('tile-${b.name}'),
        media: IconCircle.category(b.icon, tint: b.color(c)),
        title: name ?? b.label(l),
        value: amount,
        valueKey: Key('amount-${b.name}'),
        subtitle: l.planTargetPct(line.targetPct),
        valueDetail: target == null ? null : l.planOfTarget(Money.rm(target)),
        progress: income ? barValue(line) : null,
        color: line.status == BucketStatus.over ? c.fgNegative : b.color(c),
        detail: income ? percentText(l, line) : null,
        detailKey: Key('percent-${b.name}'),
        pill: words == null
            ? null
            : StatusPill(
                key: Key('status-${b.name}'),
                label: sentenceCase(words),
                tone: statusTone(tone),
              ),
        footnote: footnote,
      );
    }

    final warn = IconCircle.category(
      PhosphorIconsRegular.warningCircle,
      tint: c.fgWarning,
    );
    final received = s.uncategorizedReceivedCount;
    final moved = s.movedToSavings > Decimal.zero
        ? Text(
            l.planMovedToSavings(Money.rm(s.movedToSavings)),
            key: const Key('plan-moved'),
            style: AppText.label2.copyWith(color: c.fgMuted),
          )
        : null;
    return ListView(
      padding: const EdgeInsets.only(top: AppSpace.s24, bottom: AppSpace.s32),
      children: [
        Padding(
          padding: gutter,
          child: income
              ? AmountHeader(
                  key: const Key('plan-income'),
                  label: l.planIncome,
                  amount: Money.rm(s.income),
                )
              : AmountHeader(
                  key: const Key('plan-spent'),
                  label: l.planSpending,
                  amount: Money.rm(s.spending),
                ),
        ),
        if (s.pace != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s4,
              AppSpace.gutter,
              0,
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.trendUp,
                  size: AppSize.iconS,
                  color: c.fgMuted,
                ),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Text(
                    l.planPace(Money.rm(s.pace!)),
                    key: const Key('plan-pace'),
                    style: AppText.money(
                      AppText.label1,
                    ).copyWith(color: c.fgMuted),
                  ),
                ),
              ],
            ),
          ),
        if (income)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s24,
              AppSpace.gutter,
              0,
            ),
            child: _SplitBar(summary: s),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s24,
              AppSpace.gutter,
              0,
            ),
            child: PromoCard(
              key: const Key('plan-no-income'),
              media: const IconCircle.primary(PhosphorIconsRegular.coins),
              title: l.planNoIncome,
              body: received > 0
                  ? l.planCategoriseIncome(received)
                  : l.planAddIncome,
              actionLabel: received > 0 ? l.categorise : l.addPayment,
              onAction: received > 0
                  ? () => openUncategorized(context, ref, s.month)
                  : () => context.pushOnce(Routes.addPayment),
            ),
          ),
        const SizedBox(height: AppSpace.s16),
        if (income && received > 0)
          ListCell(
            key: const Key('plan-income-prompt'),
            media: warn,
            title: l.planCategoriseIncome(received),
            end: TertiaryButton(
              label: l.categorise,
              compact: true,
              onPressed: () => openUncategorized(context, ref, s.month),
            ),
          ),
        if (income)
          ListCell(
            key: const Key('plan-spending'),
            media: const IconCircle(PhosphorIconsRegular.receipt),
            title: l.planSpending,
            value: Money.rm(s.spending),
          ),
        if (s.uncategorizedSpentCount > 0)
          ListCell(
            key: const Key('plan-uncategorized'),
            media: warn,
            title:
                '${l.planUncategorized(s.uncategorizedSpentCount)} · '
                '${Money.rm(s.uncategorizedSpent)}',
            end: TertiaryButton(
              label: l.categorise,
              compact: true,
              onPressed: () => openUncategorized(context, ref, s.month),
            ),
          ),
        SectionHeader(title: l.planBucketsTitle),
        bucket(Bucket.needs, s.needs, amount: Money.rm(s.needs.actual)),
        bucket(Bucket.wants, s.wants, amount: Money.rm(s.wants.actual)),
        if (income)
          bucket(
            Bucket.savings,
            s.savings,
            name: l.planLeftover,
            amount: leftoverText(l, s.leftover),
            status: savingsStatus(l, s.savings, s.leftover),
            footnote: moved,
          )
        else
          // No leftover without income: show what was moved to savings.
          bucket(Bucket.savings, s.savings, amount: Money.rm(s.movedToSavings)),
        SectionHeader(title: l.planCategoriesTitle),
        if (anyCategory) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.s8,
            ),
            child: SegmentedTabs<Bucket>(
              key: const Key('plan-category-tabs'),
              segments: {for (final b in Bucket.values) b: b.label(l)},
              selected: _bucket,
              onChanged: (b) => setState(() => _bucket = b),
            ),
          ),
          ..._categories(context, s.month),
        ] else
          Padding(
            padding: gutter,
            child: Text(
              l.planNoCategoriesYet,
              key: const Key('plan-no-categories-yet'),
              style: AppText.body.copyWith(color: c.fgMuted),
            ),
          ),
      ],
    );
  }

  List<Widget> _categories(BuildContext context, YearMonth month) {
    final l = context.l10n;
    final c = context.colors;
    final all = ref.watch(planCategorySpendProvider(month));
    if (all == null) return const [];
    final list = all[_bucket]!;
    if (list.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: AppSpace.s16,
          ),
          child: Text(
            l.planNoCategorySpend(_bucket.label(l)),
            key: const Key('plan-no-categories'),
            style: AppText.body.copyWith(color: c.fgMuted),
          ),
        ),
      ];
    }
    final total = list.fold(Decimal.zero, (sum, e) => sum + e.amount);
    return [
      for (final e in list)
        () {
          final share = total == Decimal.zero
              ? 0.0
              : e.amount.toDouble() / total.toDouble();
          final color = colorFromHex(e.category.colorHex);
          return ProgressCell(
            key: Key('plan-category-${e.category.id}'),
            media: IconCircle.category(categoryIcon(e.category), tint: color),
            title: e.category.name,
            value: Money.rm(e.amount),
            subtitle: l.planPaymentCount(e.count),
            valueDetail: l.planShareOfBucket(
              (share * 100).round(),
              _bucket.label(l),
            ),
            progress: share,
            color: color,
          );
        }(),
    ];
  }
}

/// How the income splits: Needs, Wants, the uncategorized Spent and what is
/// left, as one bar in the bucket colours.
class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.summary});

  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final s = summary;
    final left = s.leftover > Decimal.zero ? s.leftover : Decimal.zero;
    final parts = [
      (s.needs.actual, c.needs, l.bucketNeeds),
      (s.wants.actual, c.wants, l.bucketWants),
      (s.uncategorizedSpent, c.fgMuted, l.uncategorized),
      (left, c.savings, l.bucketSavings),
    ].where((p) => p.$1 > Decimal.zero).toList();
    if (parts.isEmpty) return const SizedBox.shrink();
    // The cells below carry the same numbers for screen readers.
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: SizedBox(
              height: AppSpace.s8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, (amount, color, _)) in parts.indexed) ...[
                    if (i > 0)
                      SizedBox(
                        width: AppSpace.s2,
                        child: ColoredBox(color: c.bg),
                      ),
                    Expanded(
                      flex: (amount.toDouble() * 100).round().clamp(1, 1 << 30),
                      child: ColoredBox(color: color),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          Wrap(
            spacing: AppSpace.s16,
            runSpacing: AppSpace.s4,
            children: [
              for (final (_, color, label) in parts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: AppSpace.s8,
                      height: AppSpace.s8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s6),
                    Text(
                      label,
                      style: AppText.label2.copyWith(color: c.fgMuted),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
