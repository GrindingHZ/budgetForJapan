import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/insight.dart';
import '../../domain/rules/month_spending.dart';
import '../providers/insights_providers.dart';
import '../widgets/stat_row.dart';

/// Me → Insights (spec 10.1): "How did this month compare?" Six months of
/// spending on this phone as columns, then the months with a summary, newest
/// first, each with its spending and the change against the month before.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final list = ref.watch(insightsListProvider);
    final spending = ref.watch(monthSpendingProvider).value;
    final current = YearMonth.ofInstant(ref.watch(clockProvider).now());

    final top = [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.s8,
          AppSpace.gutter,
          AppSpace.s8,
        ),
        child: FlowHeader(title: l.insights, body: l.insightsIntro),
      ),
      if (spending != null)
        _SpendingOverview(spending: spending, current: current),
    ];

    Widget scroll(List<Widget> children) => ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [...top, ...children],
    );

    final Widget body;
    if (!online) {
      body = scroll([
        EmptyState(
          key: const Key('insights-signed-out'),
          illustration: BoLuiIllustration.monthly,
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
          loading: () => scroll([
            const SizedBox(height: AppSpace.s16),
            for (var i = 0; i < 4; i++) const SkeletonListCell(),
          ]),
          error: (e, _) => scroll([
            EmptyState(
              key: const Key('insights-error'),
              illustration: e is NetworkFailure
                  ? BoLuiIllustration.offline
                  : BoLuiIllustration.error,
              title: e is NetworkFailure
                  ? l.stateOfflineTitle
                  : l.insightsErrorTitle,
              body: l.insightsLoadFailed,
            ),
          ]),
          data: (s) => s.items.isEmpty
              ? scroll([
                  EmptyState(
                    key: const Key('insights-empty'),
                    illustration: BoLuiIllustration.history,
                    title: l.insightsEmptyTitle,
                    body: l.insightsEmptyBody,
                  ),
                ])
              : scroll([
                  SectionHeader(title: l.insightsMonthsTitle),
                  for (final m in s.items)
                    _MonthRow(
                      month: m,
                      spending: spending ?? const {},
                      current: current,
                    ),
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

/// The spending of the six months up to the last finished one, as columns,
/// with the picked month's total and change above.
class _SpendingOverview extends StatefulWidget {
  const _SpendingOverview({required this.spending, required this.current});

  final Map<YearMonth, Decimal> spending;
  final YearMonth current;

  static const months = 6;

  @override
  State<_SpendingOverview> createState() => _SpendingOverviewState();
}

class _SpendingOverviewState extends State<_SpendingOverview> {
  static final _short = DateFormat('MMM', 'en_US');
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final months = [
      for (var i = _SpendingOverview.months; i >= 1; i--)
        widget.current.plusMonths(-i),
    ];
    Decimal total(YearMonth m) => widget.spending[m] ?? Decimal.zero;
    final totals = [for (final m in months) total(m)];
    if (totals.every((t) => t == Decimal.zero)) return const SizedBox.shrink();

    final last = months.length - 1;
    final i = _selected ?? last;
    final month = months[i];
    final before = month.plusMonths(-1);
    final beforeName = monthName(before, widget.current);
    final change = SpendChange.of(total(month), total(before));
    final showsChange = change != null && !change.flat;
    return Padding(
      key: const Key('insights-overview'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s16,
        AppSpace.gutter,
        AppSpace.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmountHeader(
            key: const Key('insights-overview-header'),
            label: l.insightsSpentIn(monthName(month, widget.current)),
            amount: Money.rm(total(month)),
            delta: spendDeltaText(l, total(month), total(before), beforeName),
            deltaPositive: showsChange ? !change.up : null,
            deltaIcon: showsChange
                ? (change.up
                      ? PhosphorIconsBold.arrowUpRight
                      : PhosphorIconsBold.arrowDownRight)
                : null,
          ),
          const SizedBox(height: AppSpace.s24),
          ColumnChart(
            key: const Key('insights-chart'),
            values: [for (final t in totals) t.toDouble()],
            labels: [
              for (final m in months)
                _short.format(DateTime.utc(m.year, m.month)),
            ],
            valueLabel: (k) => Money.rm(totals[k]),
            emphasis: last,
            selected: _selected,
            onSelected: (k) => setState(() => _selected = k),
          ),
        ],
      ),
    );
  }
}

/// One month with a summary: its spending and the change against the month
/// before, as a stats row.
class _MonthRow extends StatelessWidget {
  const _MonthRow({
    required this.month,
    required this.spending,
    required this.current,
  });

  final InsightMonth month;
  final Map<YearMonth, Decimal> spending;
  final YearMonth current;

  static YearMonth? _parse(String s) {
    final parts = s.split('-');
    if (parts.length != 2) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return y == null || m == null ? null : YearMonth(y, m);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ai = month.summarySource == SummarySource.ai;
    final ym = _parse(month.month);
    final now = ym == null ? null : spending[ym];
    final before = ym == null ? null : spending[ym.plusMonths(-1)];
    return StatRow(
      key: Key('insight-month-${month.month}'),
      label: month.monthLabel,
      detail: ai ? l.insightsSourceAi : l.insightsSourceTemplate,
      value: now == null ? null : Money.rm(now),
      change: now == null || before == null
          ? null
          : spendChangeLabel(
              context,
              now,
              before,
              monthName(ym!.plusMonths(-1), current),
              style: AppText.label2,
            ),
      onTap: () => context.pushOnce(Routes.insightMonth(month.month)),
    );
  }
}
