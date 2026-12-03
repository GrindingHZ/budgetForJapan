import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/rules/plan_calculator.dart';
import '../providers/plan_providers.dart';
import 'plan_widgets.dart';

/// Home: this month's 50/30/20 (ui-direction.md): a section with one cell per
/// bucket, its amount, a slim bar and the status words. Tap opens Plan.
class HomePlanCard extends ConsumerWidget {
  const HomePlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final month = ref.watch(currentMonthProvider);
    final s = ref.watch(planSummaryProvider(month)).value;
    void open() => context.go(Routes.plan);

    Widget cell(Key key, Bucket b, BucketLine line, String amount) {
      final (words, status) = b == Bucket.savings
          ? savingsStatus(l, line, s!.leftover)
          : (statusWords(l, line), line.status);
      // Without income there is no target: amounts only (BR-BUD-09).
      final planned = s!.hasIncome;
      return ProgressCell(
        key: key,
        media: IconCircle.category(b.icon, tint: b.color(c)),
        title: b.label(l),
        value: amount,
        progress: planned ? barValue(line) : null,
        color: line.status == BucketStatus.over ? c.fgNegative : b.color(c),
        detail: planned ? [percentText(l, line), ?words].join(' · ') : null,
        detailColor: statusColor(c, status),
        onTap: open,
      );
    }

    return Column(
      key: const Key('home-plan-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.homePlanTitle,
          actionLabel: l.seeAll,
          onAction: open,
        ),
        if (s == null)
          const SizedBox(height: 3 * 76)
        else ...[
          if (!s.hasIncome)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                0,
                AppSpace.gutter,
                AppSpace.s4,
              ),
              child: Text(
                l.planAddIncome,
                key: const Key('home-plan-no-income'),
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
            ),
          cell(
            const Key('home-bar-needs'),
            Bucket.needs,
            s.needs,
            Money.rm(s.needs.actual),
          ),
          cell(
            const Key('home-bar-wants'),
            Bucket.wants,
            s.wants,
            Money.rm(s.wants.actual),
          ),
          cell(
            const Key('home-bar-savings'),
            Bucket.savings,
            s.savings,
            // No leftover without income: what was moved to savings.
            s.hasIncome
                ? leftoverText(l, s.leftover)
                : Money.rm(s.movedToSavings),
          ),
        ],
      ],
    );
  }
}
