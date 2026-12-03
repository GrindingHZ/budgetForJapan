import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/insight.dart';
import '../../domain/rules/month_spending.dart';
import '../providers/insights_providers.dart';
import '../widgets/stat_row.dart';

/// One month of Insights (BR-INS-05): "How did this month compare?" The
/// month's spending against the month before, the summary in a card with its
/// label, then every fact as a stats row (label, the full sentence, the value
/// and a change where there is one), so the facts stand without the AI text.
/// "Written before later changes" when a live fact differs from the facts the
/// summary was written from (BR-INS-06, TC-INS-07).
class InsightMonthScreen extends ConsumerWidget {
  const InsightMonthScreen({super.key, required this.month});

  /// `YYYY-MM`.
  final String month;

  // Recurring bills (F06) and group ranks (F10) come after the month's facts.
  static const _last = ['F06', 'F10'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final insight = ref.watch(insightProvider(month));
    final spending = ref.watch(monthSpendingProvider).value;
    final now = ref.watch(clockProvider).now();

    Widget message(
      BoLuiIllustration illustration,
      String title,
      String body,
      Key key,
    ) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        EmptyState(
          key: key,
          illustration: illustration,
          title: title,
          body: body,
        ),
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
                  BoLuiIllustration.monthly,
                  l.insightsEmptyTitle,
                  l.insightsNotFound,
                  const Key('insight-not-found'),
                )
              : e is NetworkFailure
              ? message(
                  BoLuiIllustration.offline,
                  l.stateOfflineTitle,
                  l.insightsLoadFailed,
                  const Key('insight-error'),
                )
              : message(
                  BoLuiIllustration.error,
                  l.insightsErrorTitle,
                  l.insightsLoadFailed,
                  const Key('insight-error'),
                ),
          data: (i) {
            final facts = [
              for (final f in i.facts)
                if (!_last.contains(f.id)) f,
              for (final id in _last)
                for (final f in i.facts)
                  if (f.id == id) f,
            ];
            final ym = YearMonth.ofInstant(now);
            final parts = month.split('-');
            final shown = parts.length == 2
                ? YearMonth(
                    int.tryParse(parts[0]) ?? 0,
                    int.tryParse(parts[1]) ?? 0,
                  )
                : null;
            final spent = shown == null ? null : spending?[shown];
            final before = shown == null
                ? null
                : spending?[shown.plusMonths(-1)] ?? Decimal.zero;
            final change = spent == null || before == null
                ? null
                : SpendChange.of(spent, before);
            final showsChange = change != null && !change.flat;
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
                if (spent != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      0,
                      AppSpace.gutter,
                      AppSpace.s24,
                    ),
                    child: AmountHeader(
                      key: const Key('insight-spent'),
                      label: l.insightsSpent,
                      amount: Money.rm(spent),
                      delta: spendDeltaText(
                        l,
                        spent,
                        before!,
                        monthName(shown!.plusMonths(-1), ym),
                      ),
                      deltaPositive: showsChange ? !change.up : null,
                      deltaIcon: showsChange
                          ? (change.up
                                ? PhosphorIconsBold.arrowUpRight
                                : PhosphorIconsBold.arrowDownRight)
                          : null,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                  ),
                  child: SummaryCard(insight: i),
                ),
                SectionHeader(title: l.insightsFacts),
                if (i.facts.isEmpty)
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
                for (final f in facts) FactRow(fact: f),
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

/// One fact as a stats row (BR-INS-05): what it is about, the full
/// sentence (never cut) in muted text, and its headline value on the right
/// with a change where the fact compares months.
class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.fact});

  final InsightFact fact;

  static String label(AppLocalizations l, String id) => switch (id) {
    'F01' => l.insightsFactBuckets,
    'F02' => l.insightsFactSavingsRate,
    'F03' => l.insightsFactCategories,
    'F04' => l.insightsFactTopShops,
    'F05' => l.insightsFactSmallPayments,
    'F06' => l.insightsFactBills,
    'F07' => l.insightsFactWeekends,
    'F08' => l.insightsFactLargest,
    'F09' => l.insightsFactNoCategory,
    'F10' => l.insightsFactLeaderboard,
    'F11' => l.insightsFactIncome,
    _ => l.insightsFactOther,
  };

  /// Which shown value heads the row (spec 9.1 display order); null for
  /// facts that list several things.
  static int? valueIndex(String id) => switch (id) {
    'F02' || 'F03' || 'F04' || 'F07' || 'F08' || 'F11' => 0,
    'F05' => 2,
    'F09' => 1,
    _ => null,
  };

  /// F03 and F11 compare with the average of recent months: now, average,
  /// percent. Spending up is bad, income up is good.
  static ({int percent, bool up, bool upIsGood})? change(InsightFact f) {
    if (f.id != 'F03' && f.id != 'F11') return null;
    if (f.display.length < 3) return null;
    final now = _money(f.display[0]);
    final avg = _money(f.display[1]);
    final pct = int.tryParse(f.display[2].replaceAll('%', '').trim());
    if (now == null || avg == null || pct == null || now == avg) return null;
    return (percent: pct, up: now > avg, upIsGood: f.id == 'F11');
  }

  static Decimal? _money(String s) =>
      Money.parse(s.replaceAll('RM', '').trim());

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final at = valueIndex(fact.id);
    final value = at != null && at < fact.display.length
        ? fact.display[at]
        : null;
    final ch = change(fact);
    return StatRow(
      key: Key('insight-fact-${fact.id}'),
      label: label(l, fact.id),
      detail: fact.text,
      value: value,
      change: ch == null
          ? null
          : ChangeLabel(
              percent: ch.percent,
              up: ch.up,
              upIsGood: ch.upIsGood,
              style: AppText.label2,
            ),
    );
  }
}
