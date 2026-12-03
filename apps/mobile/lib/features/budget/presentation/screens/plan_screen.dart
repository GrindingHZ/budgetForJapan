import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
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

/// Plan (50/30/20, spec 6 and 10.1), "Which bucket is off track, and by how
/// much?": month switcher, what is left (tap: what was spent) with the pace,
/// the income split as one bar with the target ticks, the uncategorized line
/// with Categorise, the buckets as meters with status pills, and the
/// categories as ranked bars with the change against the month before. Edit
/// targets opens a sheet.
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

    Widget bucket(
      Bucket b,
      BucketLine line, {
      required String amount,
      String? name,
      Widget? footnote,
    }) {
      final words = statusWords(l, line);
      final target = line.targetAmount;
      final left = leftWords(l, line, savings: b == Bucket.savings);
      // Without income there is no target: amounts only, no bar or status.
      return ProgressCell(
        key: Key('tile-${b.name}'),
        media: IconCircle.category(b.icon, tint: b.color(c)),
        title: name ?? b.label(l),
        value: amount,
        valueKey: Key('amount-${b.name}'),
        subtitle: l.planTargetPct(line.targetPct),
        valueDetail: target == null ? null : l.planOfTarget(Money.rm(target)),
        meter: income ? meterOf(line) : null,
        color: line.status == BucketStatus.over ? c.fgNegative : b.color(c),
        // What is left says more than the share; the pill gives the status.
        detail: income ? left ?? percentText(l, line) : null,
        detailKey: Key('percent-${b.name}'),
        pill: words == null
            ? null
            : StatusPill(
                key: Key('status-${b.name}'),
                label: sentenceCase(words),
                tone: statusTone(line.status),
              ),
        footnote: footnote,
      );
    }

    final warn = IconCircle.category(
      PhosphorIconsRegular.warningCircle,
      tint: c.fgWarning,
    );
    final moved = s.movedToSavings > Decimal.zero
        ? Text(
            l.planMovedToSavings(Money.rm(s.movedToSavings)),
            key: const Key('plan-moved'),
            style: AppText.label2.copyWith(color: c.fgMuted),
          )
        : null;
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
        if (s.pace != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s2),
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
          bucket(
            Bucket.savings,
            s.savings,
            name: l.planLeftover,
            amount: leftoverText(l, s),
            footnote: moved,
          )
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
  /// one scale; the change against the month before at the end.
  List<Widget> _categories(BuildContext context, PlanSummary s) {
    final l = context.l10n;
    final c = context.colors;
    final all = ref.watch(planCategorySpendProvider(s.month));
    final before = ref.watch(planCategoryBeforeProvider(s.month));
    if (all == null) return const [];
    final top = all.values
        .expand((e) => e)
        .fold<double>(0, (m, e) => math.max(m, e.amount.toDouble()));
    final prevName = _monthName.format(
      DateTime.utc(s.month.year, s.month.month - 1),
    );
    return [
      if (before != null && before.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            0,
            AppSpace.gutter,
            AppSpace.s4,
          ),
          child: Text(
            s.soFar
                ? l.planCategoriesVsSoFar(prevName)
                : l.planCategoriesVs(prevName),
            style: AppText.label2.copyWith(color: c.fgMuted),
          ),
        ),
      for (final b in Bucket.values)
        if (all[b]!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s16,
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
              change: before == null
                  ? null
                  : changeOf(e.amount, before[e.category.id] ?? Decimal.zero),
              than: prevName,
            ),
        ],
    ];
  }
}

/// One category as a ranked bar: name and amount, the bar on the shared
/// scale, the change against the month before.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    super.key,
    required this.spend,
    required this.top,
    required this.color,
    required this.change,
    required this.than,
  });

  final CategorySpend spend;
  final double top;
  final Color color;
  final ({int percent, bool up})? change;
  final String than;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final ch = change;
    final changeText = ch == null
        ? null
        : ch.up
        ? l.planChangeMore(ch.percent, than)
        : l.planChangeLess(ch.percent, than);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: AppSpace.s8,
        ),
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
                  style: AppText.money(AppText.label1).copyWith(color: c.fg),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s6),
            Row(
              children: [
                Expanded(
                  child: MeterBar(
                    value: spend.amount.toDouble(),
                    max: top <= 0 ? 1 : top,
                    color: color,
                    trackColor: Colors.transparent,
                    height: AppSpace.s8,
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: ch == null
                        ? null
                        : ChangeLabel(
                            percent: ch.percent,
                            up: ch.up,
                            semanticLabel: changeText,
                            style: AppText.label2,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// How the income splits, as one bar: Needs and Wants spent, the
/// uncategorised, what was moved to savings, and what is left (the track),
/// with the Needs and Needs + Wants targets as ticks and a legend.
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
      ...parts,
      if (left > Decimal.zero) (left, c.bgSecondary, l.planLeft),
    ];
    return Column(
      key: const Key('plan-split'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.planIncome,
                style: AppText.label1.copyWith(color: c.fg),
              ),
            ),
            Text(
              Money.rm(s.income),
              key: const Key('plan-income'),
              style: AppText.money(AppText.label1).copyWith(color: c.fg),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s12),
        SegmentedBar(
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
        ),
        const SizedBox(height: AppSpace.s12),
        // The bucket rows below read the same numbers.
        ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - AppSpace.s24) / 2;
              return Wrap(
                spacing: AppSpace.s24,
                runSpacing: AppSpace.s6,
                children: [
                  for (final (amount, color, label) in legend)
                    SizedBox(
                      width: w,
                      child: Row(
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
                          Expanded(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.label2.copyWith(color: c.fgMuted),
                            ),
                          ),
                          Text(
                            Money.rm(amount),
                            style: AppText.money(
                              AppText.label2,
                            ).copyWith(color: c.fg),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
