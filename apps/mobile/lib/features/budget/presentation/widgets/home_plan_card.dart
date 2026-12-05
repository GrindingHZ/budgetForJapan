import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../providers/plan_providers.dart';
import 'plan_widgets.dart';

/// Home: the plan in one row, a small ring per part (spent against its
/// target, the name and "spent / target" beneath). Tap opens Plan.
class HomePlanCard extends ConsumerWidget {
  const HomePlanCard({super.key});

  static const _height = 104.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(homePlanSummaryProvider).value?.$1;
    void open() => context.go(Routes.plan);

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
          const SizedBox(height: _height)
        else
          InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter,
                vertical: AppSpace.s8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (key, bucket, line, moved) in [
                    ('home-ring-needs', Bucket.needs, s.needs, null),
                    ('home-ring-wants', Bucket.wants, s.wants, null),
                    (
                      'home-ring-savings',
                      Bucket.savings,
                      s.savings,
                      s.movedToSavings,
                    ),
                  ])
                    if (bucketShown(line, moved: moved))
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s4,
                          ),
                          child: BucketDonut(
                            key: Key(key),
                            bucket: bucket,
                            line: line,
                            // No leftover without income: what was moved.
                            amount: bucket == Bucket.savings && !s.hasIncome
                                ? s.movedToSavings
                                : null,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
