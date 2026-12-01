import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/plan_targets.dart';
import '../../domain/rules/plan_calculator.dart';
import '../providers/plan_providers.dart';
import '../widgets/edit_targets_sheet.dart';
import '../widgets/plan_widgets.dart';

/// Plan (50/30/20, spec 6 and 10.1): month switcher, income headline, three
/// bucket tiles with progress and status words, the uncategorized line with
/// Categorise, the pace line and Edit targets.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final month = ref.watch(planMonthProvider);
    final current = ref.watch(currentMonthProvider);
    final summary = ref.watch(planSummaryProvider(month));
    final controller = ref.read(planMonthProvider.notifier);
    final canNext = MonthNav.next(month, current) != null;
    final label = MonthNav.label(month);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.planTitle),
        actions: [
          IconButton(
            key: const Key('plan-edit-targets'),
            tooltip: l.editTargets,
            icon: const Icon(Icons.tune),
            onPressed: () => _editTargets(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.s),
            child: Row(
              children: [
                IconButton(
                  key: const Key('plan-month-prev'),
                  tooltip: l.previousMonth,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: controller.previous,
                ),
                Expanded(
                  child: Text(
                    month == current ? l.planMonthSoFar(label) : label,
                    key: const Key('plan-month'),
                    textAlign: TextAlign.center,
                    style: BoLuiType.label,
                  ),
                ),
                IconButton(
                  key: const Key('plan-month-next'),
                  tooltip: l.nextMonth,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: canNext ? controller.next : null,
                ),
              ],
            ),
          ),
          Expanded(
            child: summary.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(child: Text(l.loadFailed)),
              data: (s) => _PlanBody(summary: s),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editTargets(BuildContext context, WidgetRef ref) async {
    final initial = ref.read(planTargetsProvider).value ?? PlanTargets.defaults;
    final next = await EditTargetsSheet.show(context, initial: initial);
    if (next == null || next == initial) return;
    await ref.read(savePlanTargetsProvider)(next);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.targetsSaved)));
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

class _PlanBody extends ConsumerWidget {
  const _PlanBody({required this.summary});

  final PlanSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final s = summary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        BoLuiSpace.m,
        BoLuiSpace.s,
        BoLuiSpace.m,
        BoLuiSpace.xl,
      ),
      children: [
        Text(l.planIncome, style: BoLuiType.label.copyWith(color: c.muted)),
        Text(
          Money.rm(s.income),
          key: const Key('plan-income'),
          style: BoLuiType.display,
        ),
        if (!s.hasIncome)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.xs),
            child: Text(
              l.planNoIncome,
              key: const Key('plan-no-income'),
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
          ),
        if (s.uncategorizedReceivedCount > 0)
          _ActionLine(
            key: const Key('plan-income-prompt'),
            text: l.planCategoriseIncome(s.uncategorizedReceivedCount),
            onTap: () => openUncategorized(context, ref, s.month),
          ),
        const SizedBox(height: BoLuiSpace.m),
        _BucketTile(
          key: const Key('tile-needs'),
          bucket: Bucket.needs,
          line: s.needs,
          amount: Money.rm(s.needs.actual),
        ),
        _BucketTile(
          key: const Key('tile-wants'),
          bucket: Bucket.wants,
          line: s.wants,
          amount: Money.rm(s.wants.actual),
        ),
        _BucketTile(
          key: const Key('tile-savings'),
          bucket: Bucket.savings,
          name: l.planLeftover,
          line: s.savings,
          amount: leftoverText(l, s.leftover),
          footnote: s.movedToSavings > Decimal.zero
              ? l.planMovedToSavings(Money.rm(s.movedToSavings))
              : null,
        ),
        const SizedBox(height: BoLuiSpace.s),
        _Line(
          label: l.planSpending,
          value: Money.rm(s.spending),
          valueKey: const Key('plan-spending'),
        ),
        if (s.uncategorizedSpentCount > 0)
          _ActionLine(
            key: const Key('plan-uncategorized'),
            text:
                '${l.planUncategorized(s.uncategorizedSpentCount)} · '
                '${Money.rm(s.uncategorizedSpent)}',
            onTap: () => openUncategorized(context, ref, s.month),
          ),
        if (s.pace != null)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.s),
            child: Text(
              l.planPace(Money.rm(s.pace!)),
              key: const Key('plan-pace'),
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
          ),
      ],
    );
  }
}

class _BucketTile extends StatelessWidget {
  const _BucketTile({
    super.key,
    required this.bucket,
    required this.line,
    required this.amount,
    this.name,
    this.footnote,
  });

  final Bucket bucket;
  final BucketLine line;
  final String amount;
  final String? name;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final color = bucket.color(c);
    final words = statusWords(l, line);
    final target = line.targetAmount;
    return Card(
      margin: const EdgeInsets.only(bottom: BoLuiSpace.s),
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: color),
                const SizedBox(width: BoLuiSpace.s),
                Expanded(
                  child: Text(name ?? bucket.label(l), style: BoLuiType.label),
                ),
                Text(
                  l.planTargetPct(line.targetPct),
                  style: BoLuiType.caption.copyWith(color: c.muted),
                ),
              ],
            ),
            const SizedBox(height: BoLuiSpace.s),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    amount,
                    key: Key('amount-${bucket.name}'),
                    style: BoLuiType.title.copyWith(
                      fontFeatures: BoLuiType.tabular,
                    ),
                  ),
                ),
                if (target != null) ...[
                  const SizedBox(width: BoLuiSpace.s),
                  Flexible(
                    child: Text(
                      l.planOfTarget(Money.rm(target)),
                      style: BoLuiType.caption.copyWith(color: c.muted),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: BoLuiSpace.s),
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
            Row(
              children: [
                Text(
                  percentText(l, line),
                  key: Key('percent-${bucket.name}'),
                  style: BoLuiType.caption,
                ),
                if (words != null) ...[
                  const SizedBox(width: BoLuiSpace.s),
                  Expanded(
                    child: Text(
                      words,
                      key: Key('status-${bucket.name}'),
                      style: BoLuiType.label.copyWith(
                        color: statusColor(c, line.status),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (footnote != null)
              Padding(
                padding: const EdgeInsets.only(top: BoLuiSpace.xs),
                child: Text(
                  footnote!,
                  key: const Key('plan-moved'),
                  style: BoLuiType.caption.copyWith(color: c.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: BoLuiSpace.xs),
    child: Row(
      children: [
        Expanded(child: Text(label, style: BoLuiType.body)),
        Text(
          value,
          key: valueKey,
          style: BoLuiType.body.copyWith(fontFeatures: BoLuiType.tabular),
        ),
      ],
    ),
  );
}

/// A line with a Categorise action (BR-BUD-03, BR-BUD-10).
class _ActionLine extends StatelessWidget {
  const _ActionLine({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: BoLuiSpace.s),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: BoLuiType.body.copyWith(color: c.warn)),
          ),
          TextButton(onPressed: onTap, child: Text(context.l10n.categorise)),
        ],
      ),
    );
  }
}
