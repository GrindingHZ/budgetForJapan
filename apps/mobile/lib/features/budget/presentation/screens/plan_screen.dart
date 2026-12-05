import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/activity_request.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/widgets/month_picker.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/slide_switcher.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/plan_targets.dart';
import '../../domain/rules/plan_calculator.dart';
import '../providers/plan_providers.dart';
import '../widgets/edit_targets_sheet.dart';
import '../widgets/plan_widgets.dart';

/// Plan (spec 6 and 10.1), "Which bucket is off track, and by how much?":
/// month switcher, what is left (tap: what was spent), the income split as
/// one ring with the target marks, the uncategorized line with Categorise,
/// the buckets (spent, target, what is left), and the categories as ranked
/// bars that open their payments. Edit targets opens a sheet.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final month = ref.watch(planMonthProvider);
    final current = ref.watch(currentMonthProvider);
    final summary = ref.watch(planSummaryProvider(month));
    // Kept warm so the month picker opens with every month at once.
    ref.watch(monthsWithPaymentsProvider);
    final controller = ref.read(planMonthProvider.notifier);
    final canNext = MonthNav.next(month, current) != null;
    final label = month == current
        ? l.monthToNow(DateLabels.monthStart(month))
        : DateLabels.monthName(month, now: ref.watch(clockProvider).now());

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
                    child: Center(
                      child: MonthPickerButton(
                        key: const Key('plan-month'),
                        label: label,
                        onTap: () async {
                          final months =
                              ref.read(monthsWithPaymentsProvider).value ??
                              [current];
                          final m = await pickMonth(
                            context,
                            months: months,
                            selected: month,
                          );
                          if (m != null) controller.select(m);
                        },
                      ),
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

/// Opens Activity with the uncategorized payments of [month], filtered before
/// it shows (TR-ARC-04: only through the router).
void openUncategorized(BuildContext context, WidgetRef ref, YearMonth month) {
  goActivity(
    context,
    ref,
    Routes.activityUncategorized(
      month.year,
      month.month,
      ref.read(clockProvider).nowMs(),
    ),
  );
}

/// Opens Activity with [categoryId]'s payments of [month].
void openCategory(
  BuildContext context,
  WidgetRef ref,
  YearMonth month,
  String categoryId,
) {
  goActivity(
    context,
    ref,
    Routes.activityCategory(
      categoryId,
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
  bool _showSpent = false;

  static final _monthName = DateFormat('MMMM', 'en_US');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final s = widget.summary;
    const gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);

    final income = s.hasIncome;
    final spend = ref.watch(planCategorySpendProvider(s.month));
    final anyCategory = spend?.values.any((e) => e.isNotEmpty) ?? false;
    final received = s.uncategorizedReceivedCount;

    // Nothing at all this month: an illustration instead of empty rows.
    if (!income &&
        s.spending == Decimal.zero &&
        s.movedToSavings == Decimal.zero &&
        received == 0) {
      return ListView(
        padding: const EdgeInsets.only(top: AppSpace.s40),
        children: [
          EmptyState(
            key: const Key('plan-empty'),
            illustration: BoLuiIllustration.pieChart,
            title: l.planNoIncome,
            body: l.planEmptyBody,
            actionLabel: l.addPayment,
            onAction: () => context.pushOnce(Routes.addPayment),
          ),
        ],
      );
    }

    // Spent and its target; under the amount what is left or the status in
    // its colour. Without income: the amount only (BR-BUD-09).
    Widget bucket(Bucket b, BucketLine line, {required String amount}) {
      final target = line.targetAmount;
      final savings = b == Bucket.savings;
      return ListCell(
        key: Key('tile-${b.name}'),
        media: IconCircle.category(b.icon, tint: b.color(c)),
        title: savings && income ? l.planLeftover : b.label(l),
        description: target == null ? null : l.planOfTarget(Money.rm(target)),
        value: amount,
        valueColor: line.status == BucketStatus.over ? c.fgNegative : null,
        valueDetail: bucketDetail(l, line, savings: savings),
        valueDetailColor: switch (line.status) {
          BucketStatus.onTrack when !savings => c.fgMuted,
          final st => statusColor(c, st),
        },
      );
    }

    final warn = IconCircle.category(
      PhosphorIconsRegular.warningCircle,
      tint: c.fgWarning,
    );
    final monthName = _monthName.format(
      DateTime.utc(s.month.year, s.month.month),
    );
    final showLeft = income && !_showSpent;
    final String heroLabel;
    final String heroAmount;
    if (showLeft) {
      heroLabel = s.spendingOverIncome
          ? l.planOverIncome
          : s.soFar
          ? l.planLeftThisMonth
          : l.planLeftIn(monthName);
      heroAmount = Money.rm(s.leftover.abs());
    } else {
      heroLabel = s.soFar ? l.homeSpentThisMonth : l.planSpentIn(monthName);
      heroAmount = Money.rm(s.spending);
    }
    final hero = Column(
      key: Key(showLeft ? 'plan-left' : 'plan-spent'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                heroLabel,
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
            ),
            if (income) ...[
              const SizedBox(width: AppSpace.s4),
              Icon(
                PhosphorIconsBold.arrowsDownUp,
                size: AppSize.iconS - 4,
                color: c.fgMuted,
              ),
            ],
          ],
        ),
        Text(
          heroAmount,
          style: AppText.amountLarge.copyWith(
            color: showLeft && s.spendingOverIncome ? c.fgNegative : c.fg,
          ),
        ),
      ],
    );

    return ListView(
      padding: const EdgeInsets.only(top: AppSpace.s24, bottom: AppSpace.s32),
      children: [
        Padding(
          padding: gutter,
          child: income
              ? Semantics(
                  button: true,
                  hint: showLeft ? l.homeShowSpent : l.homeShowLeft,
                  child: GestureDetector(
                    key: const Key('plan-hero'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _showSpent = !_showSpent),
                    child: SlideSwitcher(child: hero),
                  ),
                )
              : hero,
        ),
        if (income)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s24,
              AppSpace.gutter,
              0,
            ),
            child: _IncomeSplit(summary: s),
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
              illustration: BoLuiIllustration.noIncome,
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
        if (s.uncategorizedSpentCount > 0)
          ListCell(
            key: const Key('plan-uncategorized'),
            media: warn,
            title: l.planUncategorized(s.uncategorizedSpentCount),
            description: Money.rm(s.uncategorizedSpent),
            end: TertiaryButton(
              label: l.categorise,
              compact: true,
              onPressed: () => openUncategorized(context, ref, s.month),
            ),
          ),
        SectionHeader(title: l.planBucketsTitle),
        if (bucketShown(s.needs))
          bucket(Bucket.needs, s.needs, amount: Money.rm(s.needs.actual)),
        if (bucketShown(s.wants))
          bucket(Bucket.wants, s.wants, amount: Money.rm(s.wants.actual)),
        if (!bucketShown(s.savings, moved: s.movedToSavings))
          const SizedBox.shrink()
        else if (income)
          bucket(Bucket.savings, s.savings, amount: leftoverText(l, s))
        else
          // No leftover without income: show what was moved to savings.
          bucket(Bucket.savings, s.savings, amount: Money.rm(s.movedToSavings)),
        SectionHeader(title: l.planCategoriesTitle),
        if (anyCategory)
          ..._categories(context, s)
        else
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

  /// Ranked bars, largest first, one section per bucket in its hue, all on
  /// one scale. A row opens the category's payments of the month.
  List<Widget> _categories(BuildContext context, PlanSummary s) {
    final l = context.l10n;
    final c = context.colors;
    final all = ref.watch(planCategorySpendProvider(s.month));
    if (all == null) return const [];
    final top = all.values
        .expand((e) => e)
        .fold<double>(0, (m, e) => math.max(m, e.amount.toDouble()));
    return [
      for (final b in Bucket.values)
        if (all[b]!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s8,
              AppSpace.gutter,
              AppSpace.s4,
            ),
            child: Text(
              b.label(l),
              key: Key('plan-category-section-${b.name}'),
              style: AppText.label1.copyWith(color: c.fgMuted),
            ),
          ),
          for (final e in all[b]!)
            _CategoryBar(
              key: Key('plan-category-${e.category.id}'),
              spend: e,
              top: top,
              color: b.color(c),
              onTap: () => openCategory(context, ref, s.month, e.category.id),
            ),
        ],
    ];
  }
}

/// One category as a ranked bar: name and amount, the bar on the shared
/// scale, a chevron: it opens the category's payments.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    super.key,
    required this.spend,
    required this.top,
    required this.color,
    required this.onTap,
  });

  final CategorySpend spend;
  final double top;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: AppSpace.s12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              spend.category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.label1.copyWith(color: c.fg),
                            ),
                          ),
                          const SizedBox(width: AppSpace.s8),
                          Text(
                            Money.rm(spend.amount),
                            style: AppText.money(
                              AppText.label1,
                            ).copyWith(color: c.fg),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.s6),
                      MeterBar(
                        value: spend.amount.toDouble(),
                        max: top <= 0 ? 1 : top,
                        color: color,
                        trackColor: Colors.transparent,
                        height: AppSpace.s8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                Icon(
                  PhosphorIconsRegular.caretRight,
                  size: AppSize.iconS + 4,
                  color: c.fgMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How the income splits, as one ring: Needs and Wants spent, the
/// uncategorised, what was moved to savings and what is left (the track),
/// with the Needs and Needs + Wants targets as marks; the income inside and
/// the parts named beneath.
class _IncomeSplit extends StatelessWidget {
  const _IncomeSplit({required this.summary});

  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final s = summary;
    final leftover = s.leftover > Decimal.zero ? s.leftover : Decimal.zero;
    final saved = s.movedToSavings < leftover ? s.movedToSavings : leftover;
    final left = leftover - saved;
    final parts = [
      (s.needs.actual, c.needs, l.bucketNeeds),
      (s.wants.actual, c.wants, l.bucketWants),
      (s.uncategorizedSpent, c.fgMuted, l.uncategorized),
      (saved, c.savings, l.planSaved),
    ].where((p) => p.$1 > Decimal.zero).toList();
    final needsTarget = s.needs.targetAmount?.toDouble() ?? 0;
    final wantsTarget = s.wants.targetAmount?.toDouble() ?? 0;
    final legend = [
      for (final p in parts) (p.$2, p.$3),
      if (left > Decimal.zero) (c.bgSecondary, l.planLeft),
    ];
    return Column(
      key: const Key('plan-split'),
      children: [
        SplitDonut(
          size: 192,
          stroke: 20,
          total: s.income.toDouble(),
          segments: [
            for (final (amount, color, label) in parts)
              BarSegment(
                value: amount.toDouble(),
                color: color,
                label: '$label ${Money.rm(amount)}',
              ),
          ],
          targets: [needsTarget, needsTarget + wantsTarget],
          center: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.planIncome,
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
              Text(
                Money.rm(s.income),
                key: const Key('plan-income'),
                style: AppText.money(AppText.headline).copyWith(color: c.fg),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        // The rows below give the amounts.
        ExcludeSemantics(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpace.s16,
            runSpacing: AppSpace.s6,
            children: [
              for (final (color, label) in legend)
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
        ),
      ],
    );
  }
}
