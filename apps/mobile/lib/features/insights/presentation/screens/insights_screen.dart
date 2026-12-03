import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/insight.dart';
import '../providers/insights_providers.dart';

/// Me → Insights (spec 10.1): the months with a summary, newest first.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final list = ref.watch(insightsListProvider);
    final now = ref.watch(clockProvider).now();

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s8,
        AppSpace.gutter,
        AppSpace.s8,
      ),
      child: FlowHeader(title: l.insights, body: l.insightsIntro),
    );

    Widget scroll(List<Widget> children) => ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [header, ...children],
    );

    final Widget body;
    if (!online) {
      body = scroll([
        EmptyState(
          key: const Key('insights-signed-out'),
          icon: PhosphorIconsRegular.sparkle,
          title: l.insightsSignedOutTitle,
          body: l.insightsSignedOut,
          actionLabel: l.accountSignIn,
          onAction: () => context.pushOnce(Routes.signIn),
        ),
      ]);
    } else {
      body = RefreshIndicator(
        onRefresh: () => ref.read(insightsListProvider.notifier).refresh(),
        child: list.when(
          skipLoadingOnRefresh: false,
          loading: () =>
              scroll([for (var i = 0; i < 4; i++) const _LoadingCell()]),
          error: (_, _) => scroll([
            EmptyState(
              key: const Key('insights-error'),
              icon: PhosphorIconsRegular.cloudSlash,
              title: l.insightsErrorTitle,
              body: l.insightsLoadFailed,
            ),
          ]),
          data: (s) => s.items.isEmpty
              ? scroll([
                  EmptyState(
                    key: const Key('insights-empty'),
                    icon: PhosphorIconsRegular.calendarBlank,
                    title: l.insightsEmptyTitle,
                    body: l.insightsEmpty,
                  ),
                ])
              : scroll([
                  for (final m in s.items) _MonthCell(month: m, now: now),
                  if (s.hasMore)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s8),
                      child: Center(
                        child: s.loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpace.s12),
                                child: SizedBox.square(
                                  dimension: AppSize.iconM,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              )
                            : TertiaryButton(
                                key: const Key('insights-more'),
                                label: l.insightsLoadMore,
                                onPressed: () => ref
                                    .read(insightsListProvider.notifier)
                                    .loadMore(),
                              ),
                      ),
                    ),
                ]),
        ),
      );
    }
    return Scaffold(
      backgroundColor: c.bg,
      appBar: const AppTopBar(),
      body: body,
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({required this.month, required this.now});

  final InsightMonth month;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ai = month.summarySource == SummarySource.ai;
    return ListCell.navigation(
      key: Key('insight-month-${month.month}'),
      media: IconCircle.primary(
        ai ? PhosphorIconsRegular.sparkle : PhosphorIconsRegular.listBullets,
      ),
      title: month.monthLabel,
      description:
          '${ai ? l.insightsSourceAi : l.insightsSourceTemplate} · '
          '${l.insightsWrittenAt(DateLabels.dayTime(month.writtenAt.millisecondsSinceEpoch, now: now))}',
      onTap: () => context.pushOnce(Routes.insightMonth(month.month)),
    );
  }
}

/// A static placeholder row while the months load (no endless animation).
class _LoadingCell extends StatelessWidget {
  const _LoadingCell();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget block(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c.bgAlternate,
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        children: [
          Container(
            width: AppSize.media,
            height: AppSize.media,
            decoration: BoxDecoration(
              color: c.bgAlternate,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              block(120, 14),
              const SizedBox(height: AppSpace.s8),
              block(180, 12),
            ],
          ),
        ],
      ),
    );
  }
}
