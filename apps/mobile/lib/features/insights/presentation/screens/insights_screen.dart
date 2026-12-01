import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../domain/entities/insight.dart';
import '../providers/insights_providers.dart';
import '../widgets/generate_now_action.dart';

/// Me → Insights (spec 10.1): the months with a summary, newest first.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final list = ref.watch(insightsListProvider);
    final now = ref.watch(clockProvider).now();

    Widget message(String text, {Key? key, Widget? action}) => ListView(
      padding: const EdgeInsets.all(BoLuiSpace.l),
      children: [
        Icon(Icons.insights_outlined, size: 40, color: c.muted),
        const SizedBox(height: BoLuiSpace.m),
        Text(
          text,
          key: key,
          textAlign: TextAlign.center,
          style: BoLuiType.body.copyWith(color: c.muted),
        ),
        if (action != null) ...[
          const SizedBox(height: BoLuiSpace.m),
          Center(child: action),
        ],
      ],
    );

    final Widget body;
    if (!online) {
      body = message(
        l.insightsSignedOut,
        key: const Key('insights-signed-out'),
        action: FilledButton(
          onPressed: () => context.push(Routes.signIn),
          child: Text(l.accountSignIn),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => ref.read(insightsListProvider.notifier).refresh(),
        child: list.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              message(l.insightsLoadFailed, key: const Key('insights-error')),
          data: (s) => s.items.isEmpty
              ? message(l.insightsEmpty, key: const Key('insights-empty'))
              : ListView(
                  padding: const EdgeInsets.all(BoLuiSpace.m),
                  children: [
                    for (final m in s.items) ...[
                      _MonthCard(month: m, now: now),
                      const SizedBox(height: BoLuiSpace.s),
                    ],
                    if (s.hasMore)
                      Center(
                        child: s.loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(BoLuiSpace.s),
                                child: CircularProgressIndicator(),
                              )
                            : TextButton(
                                key: const Key('insights-more'),
                                onPressed: () => ref
                                    .read(insightsListProvider.notifier)
                                    .loadMore(),
                                child: Text(l.insightsLoadMore),
                              ),
                      ),
                  ],
                ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l.insights),
        actions: [
          if (online)
            GenerateNowAction(
              month: () => ref.read(previousMonthProvider),
              onDone: (month) {
                ref.invalidate(insightsListProvider);
                ref.invalidate(insightProvider(month));
              },
            ),
        ],
      ),
      body: body,
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.month, required this.now});

  final InsightMonth month;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final ai = month.summarySource == SummarySource.ai;
    return Card(
      child: ListTile(
        key: Key('insight-month-${month.month}'),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: BoLuiSpace.m,
          vertical: BoLuiSpace.xs,
        ),
        leading: Icon(
          ai ? Icons.auto_awesome_outlined : Icons.list_alt_outlined,
          color: c.primary,
        ),
        title: Text(month.monthLabel, style: BoLuiType.title),
        subtitle: Text(
          '${ai ? l.insightsSourceAi : l.insightsSourceTemplate} · '
          '${l.insightsWrittenAt(DateLabels.dayTime(month.writtenAt.millisecondsSinceEpoch, now: now))}',
          style: BoLuiType.caption.copyWith(color: c.muted),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(Routes.insightMonth(month.month)),
      ),
    );
  }
}
