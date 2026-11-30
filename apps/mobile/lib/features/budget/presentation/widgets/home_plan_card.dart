import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../providers/plan_providers.dart';
import 'plan_widgets.dart';

/// Home: this month's 50/30/20 card (ui-direction.md): three horizontal bars
/// Needs/Wants/Savings with status words. Tap opens Plan.
class HomePlanCard extends ConsumerWidget {
  const HomePlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final month = ref.watch(currentMonthProvider);
    final s = ref.watch(planSummaryProvider(month)).value;
    return Card(
      key: const Key('home-plan-card'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
        onTap: () => context.go(Routes.plan),
        child: Padding(
          padding: const EdgeInsets.all(BoLuiSpace.m),
          child: s == null
              ? const SizedBox(height: 96)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(l.homePlanTitle, style: BoLuiType.title),
                        ),
                        Icon(Icons.chevron_right, color: c.muted),
                      ],
                    ),
                    const SizedBox(height: BoLuiSpace.xs),
                    Text(
                      s.hasIncome
                          ? '${l.planIncome} ${Money.rm(s.income)}'
                          : l.planNoIncome,
                      style: BoLuiType.caption.copyWith(color: c.muted),
                    ),
                    const SizedBox(height: BoLuiSpace.m),
                    PlanBar(
                      key: const Key('home-bar-needs'),
                      name: l.bucketNeeds,
                      amount: Money.rm(s.needs.actual),
                      line: s.needs,
                      color: c.needs,
                    ),
                    const SizedBox(height: BoLuiSpace.s),
                    PlanBar(
                      key: const Key('home-bar-wants'),
                      name: l.bucketWants,
                      amount: Money.rm(s.wants.actual),
                      line: s.wants,
                      color: c.wants,
                    ),
                    const SizedBox(height: BoLuiSpace.s),
                    PlanBar(
                      key: const Key('home-bar-savings'),
                      name: l.bucketSavings,
                      amount: leftoverText(l, s.leftover),
                      line: s.savings,
                      color: c.savings,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
