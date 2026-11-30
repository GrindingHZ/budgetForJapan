import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/entities/insight.dart';
import '../providers/insights_providers.dart';
import '../widgets/generate_now_action.dart';

/// One month of Insights (BR-INS-05): the summary first in a tinted card with
/// its label, then every fact as its own row, so the facts stand without the
/// AI text. "Written before later changes" when a live fact differs from the
/// facts the summary was written from (BR-INS-06, TC-INS-07).
class InsightMonthScreen extends ConsumerWidget {
  const InsightMonthScreen({super.key, required this.month});

  /// `YYYY-MM`.
  final String month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final insight = ref.watch(insightProvider(month));
    Widget message(String text, Key key) => ListView(
      padding: const EdgeInsets.all(BoLuiSpace.l),
      children: [
        Text(
          text,
          key: key,
          textAlign: TextAlign.center,
          style: BoLuiType.body.copyWith(color: c.muted),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(insight.value?.monthLabel ?? month),
        actions: [
          GenerateNowAction(
            month: () => month,
            onDone: (m) {
              ref.invalidate(insightProvider(m));
              ref.invalidate(insightsListProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(insightProvider(month).future),
        child: insight.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => e is ApiFailure && e.code == ApiErrorCode.notFound
              ? message(l.insightsNotFound, const Key('insight-not-found'))
              : message(l.insightsLoadFailed, const Key('insight-error')),
          data: (i) => ListView(
            padding: const EdgeInsets.all(BoLuiSpace.m),
            children: [
              SummaryCard(insight: i),
              const SizedBox(height: BoLuiSpace.l),
              Text(l.insightsFacts, style: BoLuiType.title),
              const SizedBox(height: BoLuiSpace.s),
              if (i.facts.isEmpty)
                Text(
                  l.insightsNoFacts,
                  key: const Key('insight-no-facts'),
                  style: BoLuiType.body.copyWith(color: c.muted),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final (n, f) in i.facts.indexed) ...[
                        if (n > 0) const Divider(height: 1),
                        FactRow(fact: f),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The stored summary in a tinted card with the honest-AI label.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.insight});

  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final ai = insight.summarySource == SummarySource.ai;
    return Container(
      key: const Key('insight-summary'),
      decoration: BoxDecoration(
        color: c.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
        border: Border.all(color: c.primary.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.all(BoLuiSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ai ? Icons.auto_awesome_outlined : Icons.list_alt_outlined,
                size: 16,
                color: c.primary,
              ),
              const SizedBox(width: BoLuiSpace.xs),
              Expanded(
                child: Text(
                  ai ? l.insightsSummaryByAi : l.insightsSummaryByTemplate,
                  key: const Key('insight-summary-label'),
                  style: BoLuiType.caption.copyWith(color: c.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: BoLuiSpace.s),
          Text(
            insight.summary,
            key: const Key('insight-summary-text'),
            style: BoLuiType.body.copyWith(color: c.ink),
          ),
          if (insight.changedSinceWritten) ...[
            const SizedBox(height: BoLuiSpace.s),
            Container(
              key: const Key('insight-changed'),
              decoration: BoxDecoration(
                color: c.warn.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
              ),
              padding: const EdgeInsets.all(BoLuiSpace.s),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.history, size: 18, color: c.warn),
                  const SizedBox(width: BoLuiSpace.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.insightsChangedNotice,
                          style: BoLuiType.label.copyWith(color: c.warn),
                        ),
                        Text(
                          l.insightsChangedBody,
                          style: BoLuiType.caption.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One fact as its own line (BR-INS-05).
class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.fact});

  final InsightFact fact;

  @override
  Widget build(BuildContext context) => Padding(
    key: Key('insight-fact-${fact.id}'),
    padding: const EdgeInsets.symmetric(
      horizontal: BoLuiSpace.m,
      vertical: BoLuiSpace.s + 4,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Icon(
            Icons.circle,
            size: 6,
            color: BoLuiColors.of(context).muted,
          ),
        ),
        const SizedBox(width: BoLuiSpace.s + 4),
        Expanded(
          child: Text(
            fact.text,
            style: BoLuiType.body.copyWith(fontFeatures: BoLuiType.tabular),
          ),
        ),
      ],
    ),
  );
}
