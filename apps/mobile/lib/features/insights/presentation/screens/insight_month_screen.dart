import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/insight.dart';
import '../providers/insights_providers.dart';

/// One month of Insights (BR-INS-05): the summary first in a card with its
/// label, then every fact as its own row, so the facts stand without the AI
/// text; recurring bills (F06) and group ranks (F10) get their own sections.
/// "Written before later changes" when a live fact differs from the facts the
/// summary was written from (BR-INS-06, TC-INS-07).
class InsightMonthScreen extends ConsumerWidget {
  const InsightMonthScreen({super.key, required this.month});

  /// `YYYY-MM`.
  final String month;

  static const _recurring = 'F06';
  static const _groups = 'F10';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final insight = ref.watch(insightProvider(month));
    final now = ref.watch(clockProvider).now();

    Widget message(IconData icon, String title, String body, Key key) =>
        ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            EmptyState(key: key, icon: icon, title: title, body: body),
          ],
        );

    Widget section(String title, List<InsightFact> facts) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title),
        for (final f in facts) FactRow(fact: f),
      ],
    );

    return Scaffold(
      backgroundColor: c.bg,
      appBar: const AppTopBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(insightProvider(month).future),
        child: insight.when(
          skipLoadingOnRefresh: false,
          loading: () => const SizedBox.shrink(),
          error: (e, _) => e is ApiFailure && e.code == ApiErrorCode.notFound
              ? message(
                  PhosphorIconsRegular.calendarBlank,
                  l.insightsEmptyTitle,
                  l.insightsNotFound,
                  const Key('insight-not-found'),
                )
              : message(
                  PhosphorIconsRegular.cloudSlash,
                  l.insightsErrorTitle,
                  l.insightsLoadFailed,
                  const Key('insight-error'),
                ),
          data: (i) {
            final main = [
              for (final f in i.facts)
                if (f.id != _recurring && f.id != _groups) f,
            ];
            final recurring = [
              for (final f in i.facts)
                if (f.id == _recurring) f,
            ];
            final groups = [
              for (final f in i.facts)
                if (f.id == _groups) f,
            ];
            return ListView(
              padding: const EdgeInsets.only(bottom: AppSpace.s32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    AppSpace.s8,
                    AppSpace.gutter,
                    AppSpace.s24,
                  ),
                  child: FlowHeader(
                    title: i.monthLabel,
                    body: l.insightsWrittenAt(
                      DateLabels.dayTime(
                        i.writtenAt.millisecondsSinceEpoch,
                        now: now,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                  ),
                  child: SummaryCard(insight: i),
                ),
                if (i.facts.isEmpty) ...[
                  SectionHeader(title: l.insightsFacts),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.gutter,
                    ),
                    child: Text(
                      l.insightsNoFacts,
                      key: const Key('insight-no-facts'),
                      style: AppText.body.copyWith(color: c.fgMuted),
                    ),
                  ),
                ],
                if (main.isNotEmpty) section(l.insightsFacts, main),
                if (recurring.isNotEmpty)
                  section(l.insightsRecurringTitle, recurring),
                if (groups.isNotEmpty) section(l.insightsGroupsTitle, groups),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The stored summary in a filled card with the honest-AI label.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.insight});

  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final ai = insight.summarySource == SummarySource.ai;
    return Container(
      key: const Key('insight-summary'),
      decoration: BoxDecoration(
        color: c.bgAlternate,
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
      ),
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ai
                    ? PhosphorIconsFill.sparkle
                    : PhosphorIconsRegular.listBullets,
                size: AppSize.iconS,
                color: c.fgPrimary,
              ),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: Text(
                  ai ? l.insightsSummaryByAi : l.insightsSummaryByTemplate,
                  key: const Key('insight-summary-label'),
                  style: AppText.caption.copyWith(color: c.fgPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          Text(
            insight.summary,
            key: const Key('insight-summary-text'),
            style: AppText.money(AppText.body).copyWith(color: c.fg),
          ),
          if (insight.changedSinceWritten) ...[
            const SizedBox(height: AppSpace.s16),
            Container(
              key: const Key('insight-changed'),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(AppRadius.r12),
              ),
              padding: const EdgeInsets.all(AppSpace.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    PhosphorIconsRegular.clockCounterClockwise,
                    size: AppSize.iconS + 4,
                    color: c.fgWarning,
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.insightsChangedNotice,
                          style: AppText.label1.copyWith(color: c.fgWarning),
                        ),
                        const SizedBox(height: AppSpace.s2),
                        Text(
                          l.insightsChangedBody,
                          style: AppText.label2.copyWith(color: c.fgMuted),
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

/// One fact as its own row (BR-INS-05): an icon for its kind and the full
/// sentence, never cut.
class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.fact});

  final InsightFact fact;

  static IconData iconFor(String id) => switch (id) {
    'F01' => PhosphorIconsRegular.chartPieSlice,
    'F02' => PhosphorIconsRegular.piggyBank,
    'F03' => PhosphorIconsRegular.trendUp,
    'F04' => PhosphorIconsRegular.storefront,
    'F05' => PhosphorIconsRegular.coffee,
    'F06' => PhosphorIconsRegular.repeat,
    'F07' => PhosphorIconsRegular.calendarDots,
    'F08' => PhosphorIconsRegular.receipt,
    'F09' => PhosphorIconsRegular.question,
    'F10' => PhosphorIconsRegular.trophy,
    'F11' => PhosphorIconsRegular.coins,
    _ => PhosphorIconsRegular.lightbulb,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      key: Key('insight-fact-${fact.id}'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconCircle(iconFor(fact.id)),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: Text(
                fact.text,
                style: AppText.money(AppText.body).copyWith(color: c.fg),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
