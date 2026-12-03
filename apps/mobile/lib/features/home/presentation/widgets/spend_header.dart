import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/home_providers.dart';

/// Home: "Spent this month" with the change against last month, a running
/// total chart to scrub, and the period chips. The round button hides the
/// chart.
class SpendHeader extends ConsumerStatefulWidget {
  const SpendHeader({super.key});

  @override
  ConsumerState<SpendHeader> createState() => _SpendHeaderState();
}

class _SpendHeaderState extends ConsumerState<SpendHeader> {
  SpendRange _range = SpendRange.month;
  int? _scrub;
  bool _collapsed = false;

  static final _day = DateFormat('d MMM', 'en_US');
  static final _dayYear = DateFormat('d MMM yyyy', 'en_US');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final overview = ref.watch(spendOverviewProvider(_range)).value;
    if (overview == null) {
      return const SizedBox(height: AppSize.control + AppSpace.s24);
    }
    final o = overview;
    final at = _scrub != null && _scrub! < o.values.length ? _scrub : null;

    final String label;
    final String amount;
    if (at != null) {
      final day = o.days[at];
      final last = o.days.last;
      label = l.homeSpentBy(
        (day.year == last.year ? _day : _dayYear).format(day),
      );
      amount = Money.rm(Decimal.parse(o.values[at].toStringAsFixed(2)));
    } else {
      label = switch (o.range) {
        SpendRange.week => l.homeSpentWeek,
        SpendRange.month => l.homeSpentThisMonth,
        SpendRange.threeMonths => l.homeSpent3Months,
        SpendRange.year => l.homeSpentYear,
        SpendRange.all => l.homeSpentAll,
      };
      amount = Money.rm(o.total);
    }

    String? delta;
    bool? good;
    IconData? icon;
    final prev = o.previous;
    if (at == null && prev != null) {
      final than = switch (o.range) {
        SpendRange.week => l.homeVsWeekBefore,
        SpendRange.month => l.homeVsLastMonth,
        SpendRange.threeMonths => l.homeVs3MonthsBefore,
        SpendRange.year || SpendRange.all => l.homeVsYearBefore,
      };
      final diff = o.total - prev;
      if (diff > Decimal.zero) {
        delta = l.homeDeltaMore(Money.rm(diff), than);
        good = false;
        icon = PhosphorIconsBold.arrowUpRight;
      } else if (diff < Decimal.zero) {
        delta = l.homeDeltaLess(Money.rm(-diff), than);
        good = true;
        icon = PhosphorIconsBold.arrowDownRight;
      } else {
        delta = l.homeDeltaSame(than);
      }
    }

    // Scrubbing hides the comparison but keeps its line, so the chart under
    // the finger does not jump.
    if (at != null && prev != null) delta = '\u00A0';
    final showChart = !_collapsed && o.hasPayments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: AmountHeader(
            key: const Key('home-spent'),
            label: label,
            amount: amount,
            delta: delta,
            deltaPositive: good,
            deltaIcon: icon,
            trailing: o.hasPayments
                ? CircleIconButton(
                    key: const Key('home-chart-toggle'),
                    icon: _collapsed
                        ? PhosphorIconsRegular.caretDown
                        : PhosphorIconsRegular.caretUp,
                    tooltip: _collapsed ? l.homeShowChart : l.homeHideChart,
                    onPressed: () => setState(() {
                      _collapsed = !_collapsed;
                      _scrub = null;
                    }),
                  )
                : null,
          ),
        ),
        AnimatedSize(
          duration: AppMotion.moderate2,
          curve: AppMotion.global,
          alignment: Alignment.topCenter,
          child: showChart
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    AppSpace.s24,
                    AppSpace.gutter,
                    0,
                  ),
                  child: Column(
                    children: [
                      LineChart(
                        key: const Key('home-chart'),
                        values: o.values,
                        stepped: true,
                        slots: o.slots,
                        onScrub: (i) => setState(() => _scrub = i),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _Ends(
                        start: o.days.first,
                        end: o.days.first.add(Duration(days: o.slots - 1)),
                      ),
                      const SizedBox(height: AppSpace.s16),
                      // Fewer periods keep the spacing of all five.
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: o.ranges.length / SpendRange.values.length,
                        child: PeriodChips<SpendRange>(
                          key: const Key('home-periods'),
                          periods: {
                            for (final r in o.ranges) r: _periodLabel(l, r),
                          },
                          selected: o.range,
                          onChanged: (r) => setState(() {
                            _range = r;
                            _scrub = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  static String _periodLabel(AppLocalizations l, SpendRange r) => switch (r) {
    SpendRange.week => l.homePeriodWeek,
    SpendRange.month => l.homePeriodMonth,
    SpendRange.threeMonths => l.homePeriod3Months,
    SpendRange.year => l.homePeriodYear,
    SpendRange.all => l.homePeriodAll,
  };
}

/// The first and last day of the chart's window under its baseline.
class _Ends extends StatelessWidget {
  const _Ends({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  static final _day = DateFormat('d MMM', 'en_US');
  static final _dayYear = DateFormat('d MMM yyyy', 'en_US');

  @override
  Widget build(BuildContext context) {
    final style = AppText.legal.copyWith(color: context.colors.fgMuted);
    final f = start.year == end.year ? _day : _dayYear;
    return Row(
      key: const Key('home-chart-ends'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(f.format(start), style: style),
        Text(f.format(end), style: style),
      ],
    );
  }
}
