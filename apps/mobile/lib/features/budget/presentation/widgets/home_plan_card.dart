import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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

/// Home: this month's 50/30/20 as a meter list (Coinbase's Crypto / Cash
/// rows): each bucket's amount, a meter against its target and the status
/// words. Tap opens Plan.
class HomePlanCard extends ConsumerWidget {
  const HomePlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final home = ref.watch(homePlanSummaryProvider).value;
    final s = home?.$1;
    final basedOn = home?.$2;
    void open() => context.go(Routes.plan);

    Widget cell(Key key, Bucket b, BucketLine line, String amount) {
      final words = statusWords(l, line);
      // Without income there is no target: amounts only (BR-BUD-09).
      final planned = s!.hasIncome;
      return ProgressCell(
        key: key,
        media: IconCircle.category(b.icon, tint: b.color(c)),
        title: b.label(l),
        value: amount,
        meter: planned ? meterOf(line) : null,
        color: line.status == BucketStatus.over ? c.fgNegative : b.color(c),
        // Status first, in its colour; the share of the target on the right.
        detail: planned ? sentenceCase(words ?? percentText(l, line)) : null,
        detailColor: statusColor(c, line.status),
        pill: planned && words != null
            ? Text(
                percentText(l, line),
                style: AppText.money(AppText.label2).copyWith(color: c.fgMuted),
              )
            : null,
        onTap: open,
        chevron: true,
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
          if (basedOn != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                0,
                AppSpace.gutter,
                AppSpace.s4,
              ),
              child: Text(
                l.homeBasedOn(
                  DateFormat(
                    'MMMM',
                    'en_US',
                  ).format(DateTime.utc(basedOn.year, basedOn.month)),
                ),
                key: const Key('home-plan-based-on'),
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
            )
          else if (!s.hasIncome)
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
          if (bucketShown(s.needs))
            cell(
              const Key('home-bar-needs'),
              Bucket.needs,
              s.needs,
              Money.rm(s.needs.actual),
            ),
          if (bucketShown(s.wants))
            cell(
              const Key('home-bar-wants'),
              Bucket.wants,
              s.wants,
              Money.rm(s.wants.actual),
            ),
          if (bucketShown(s.savings, moved: s.movedToSavings))
            cell(
              const Key('home-bar-savings'),
              Bucket.savings,
              s.savings,
              // No leftover without income: what was moved to savings.
              s.hasIncome ? leftoverText(l, s) : Money.rm(s.movedToSavings),
            ),
        ],
      ],
    );
  }
}
