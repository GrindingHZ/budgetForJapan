import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/slide_switcher.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/home_providers.dart';

/// Home's hero: "Left to spend" (the month's limit less what was spent, with
/// a daily amount) or "Spent this month" (with the change against last month
/// at the same day); a tap switches and the choice is kept. Under it the
/// running total to scrub, against last month's (grey dashed) and the limit
/// (dashed level), and the period chips. The round button hides the chart.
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
  static final _monthName = DateFormat('MMMM', 'en_US');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final overview = ref.watch(spendOverviewProvider(_range)).value;
    final allowanceAsync = ref.watch(homeAllowanceProvider);
    final saved = ref.watch(homeHeroProvider);
    if (overview == null ||
        allowanceAsync.isLoading && !allowanceAsync.hasValue ||
        saved.isLoading && !saved.hasValue) {
      return const SizedBox(height: AppSize.control + AppSpace.s24);
    }
    final o = overview;
    final allowance = allowanceAsync.value;
    final mode = allowance == null
        ? HomeHero.spent
        : saved.value ?? HomeHero.left;
    final at = _scrub != null && _scrub! < o.values.length ? _scrub : null;
    final month = o.range == SpendRange.month;
    final compare = month ? o.compare : null;

    final String label;
    final String amount;
    String? delta;
    bool? good;
    IconData? icon;
    String? note;

    void compareWith(Decimal diff, String than) {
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

    if (at != null) {
      final day = o.days[at];
      final last = o.days.last;
      label = l.homeSpentBy(
        (day.year == last.year ? _day : _dayYear).format(day),
      );
      amount = Money.rm(_dec(o.values[at]));
      if (compare != null && at < compare.length) {
        final then = DateTime.utc(day.year, day.month - 1, day.day);
        compareWith(
          _dec(o.values[at]) - _dec(compare[at]),
          l.homeVsByDate(_day.format(then)),
        );
      } else if (o.previous != null) {
        // Keeps the line, so the chart under the finger does not jump.
        delta = ' ';
      }
    } else if (mode == HomeHero.left) {
      final a = allowance!;
      label = a.over ? l.homeOverLimit : l.homeLeftToSpend;
      amount = Money.rm(a.over ? -a.left : a.left);
      if (a.over) {
        delta = l.homeOverOf(Money.rm(a.spent), Money.rm(a.limit));
        good = false;
        icon = PhosphorIconsBold.arrowUpRight;
      } else if (a.daysLeft == 1) {
        delta = l.homeOfLimit(Money.rm(a.limit));
      } else if (a.perDay case final perDay?) {
        delta = l.homePerDay(Money.rm(perDay), a.daysLeft);
      }
      if (a.fromEarlierMonth) {
        note = l.homeBasedOn(
          _monthName.format(
            DateTime.utc(a.incomeMonth.year, a.incomeMonth.month),
          ),
        );
      }
    } else {
      label = switch (o.range) {
        SpendRange.week => l.homeSpentWeek,
        SpendRange.month => l.homeSpentThisMonth,
        SpendRange.threeMonths => l.homeSpent3Months,
        SpendRange.year => l.homeSpentYear,
        SpendRange.all => l.homeSpentAll,
      };
      amount = Money.rm(o.total);
      if (o.previous case final prev?) {
        compareWith(o.total - prev, switch (o.range) {
          SpendRange.week => l.homeVsWeekBefore,
          SpendRange.month => l.homeVsLastMonth,
          SpendRange.threeMonths => l.homeVs3MonthsBefore,
          SpendRange.year || SpendRange.all => l.homeVsYearBefore,
        });
      }
    }

    final canSwitch = allowance != null && at == null;
    final showChart = !_collapsed && o.hasPayments;
    final limit = month ? allowance?.limit : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Hero(
                  key: const Key('home-spent'),
                  shows: mode.name,
                  label: label,
                  amount: amount,
                  delta: delta,
                  deltaPositive: good,
                  deltaIcon: icon,
                  note: note,
                  // Both figures named, the shown one filled: plainly a switch.
                  switcher: canSwitch && at == null
                      ? SegmentedTabs<HomeHero>(
                          key: const Key('home-hero-switch'),
                          compact: true,
                          segments: {
                            HomeHero.left: allowance.over
                                ? l.homeOverLimit
                                : l.homeLeftToSpend,
                            HomeHero.spent: switch (o.range) {
                              SpendRange.week => l.homeSpentWeek,
                              SpendRange.month => l.homeSpentThisMonth,
                              SpendRange.threeMonths => l.homeSpent3Months,
                              SpendRange.year => l.homeSpentYear,
                              SpendRange.all => l.homeSpentAll,
                            },
                          },
                          selected: mode,
                          onChanged: (m) =>
                              ref.read(homeHeroProvider.notifier).set(m),
                        )
                      : null,
                  switchHint: canSwitch
                      ? (mode == HomeHero.left
                            ? l.homeShowSpent
                            : l.homeShowLeft)
                      : null,
                  onSwitch: canSwitch
                      ? () => ref
                            .read(homeHeroProvider.notifier)
                            .set(
                              mode == HomeHero.left
                                  ? HomeHero.spent
                                  : HomeHero.left,
                            )
                      : null,
                ),
              ),
              if (o.hasPayments)
                CircleIconButton(
                  key: const Key('home-chart-toggle'),
                  icon: _collapsed
                      ? PhosphorIconsRegular.caretDown
                      : PhosphorIconsRegular.caretUp,
                  tooltip: _collapsed ? l.homeShowChart : l.homeHideChart,
                  onPressed: () => setState(() {
                    _collapsed = !_collapsed;
                    _scrub = null;
                  }),
                ),
            ],
          ),
        ),
        if (allowance == null && o.hasPayments)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s4,
              AppSpace.gutter,
              0,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                link: true,
                child: InkWell(
                  key: const Key('home-add-income'),
                  onTap: () => context.pushOnce(Routes.addPayment),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                    child: Text(
                      l.homeAddIncome,
                      style: AppText.label1.copyWith(color: c.fgPrimary),
                    ),
                  ),
                ),
              ),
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
                      AnimatedSwitcher(
                        key: const Key('home-chart'),
                        duration:
                            MediaQuery.maybeDisableAnimationsOf(context) ??
                                false
                            ? Duration.zero
                            : AppMotion.moderate2,
                        switchInCurve: AppMotion.global,
                        switchOutCurve: AppMotion.global,
                        child: LineChart(
                          key: ValueKey(o.range),
                          values: o.values,
                          stepped: true,
                          slots: o.slots,
                          compare: compare,
                          reference: limit?.toDouble(),
                          onScrub: (i) => setState(() => _scrub = i),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _Ends(
                        start: o.days.first,
                        end: o.days.first.add(Duration(days: o.slots - 1)),
                      ),
                      if (compare != null || limit != null) ...[
                        const SizedBox(height: AppSpace.s8),
                        _Legend(
                          now: o.days.last,
                          compare: compare != null,
                          limit: limit,
                        ),
                      ],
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

  static Decimal _dec(double v) => Decimal.parse(v.toStringAsFixed(2));

  static String _periodLabel(AppLocalizations l, SpendRange r) => switch (r) {
    SpendRange.week => l.homePeriodWeek,
    SpendRange.month => l.homePeriodMonth,
    SpendRange.threeMonths => l.homePeriod3Months,
    SpendRange.year => l.homePeriodYear,
    SpendRange.all => l.homePeriodAll,
  };
}

/// The balance block, Coinbase style: muted label with a swap icon when it
/// can switch, the large amount, a coloured or muted line, a muted note.
class _Hero extends StatelessWidget {
  const _Hero({
    super.key,
    required this.shows,
    required this.label,
    required this.amount,
    this.delta,
    this.deltaPositive,
    this.deltaIcon,
    this.note,
    this.switchHint,
    this.onSwitch,
    this.switcher,
  });

  /// Which figure this is; a change slides the new one in.
  final String shows;
  final String label;
  final String amount;
  final String? delta;
  final bool? deltaPositive;
  final IconData? deltaIcon;
  final String? note;
  final String? switchHint;
  final VoidCallback? onSwitch;

  /// Takes the label's place; stays put while the figure slides.
  final Widget? switcher;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final deltaColor = switch (deltaPositive) {
      true => c.fgPositive,
      false => c.fgNegative,
      null => c.fgMuted,
    };
    final header =
        switcher ??
        Text(label, style: AppText.label2.copyWith(color: c.fgMuted));
    final figure = Column(
      key: ValueKey(shows),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(amount, style: AppText.amountLarge.copyWith(color: c.fg)),
        if (delta != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (deltaIcon != null) ...[
                Icon(deltaIcon, size: AppSize.iconS - 2, color: deltaColor),
                const SizedBox(width: AppSpace.s4),
              ],
              Flexible(
                child: Text(
                  delta!,
                  style: AppText.money(
                    AppText.label1,
                  ).copyWith(color: deltaColor),
                ),
              ),
            ],
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s2),
            child: Text(
              note!,
              key: const Key('home-based-on'),
              style: AppText.label2.copyWith(color: c.fgMuted),
            ),
          ),
      ],
    );
    final body = SlideSwitcher(child: figure);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        if (switcher != null) const SizedBox(height: AppSpace.s8),
        if (onSwitch == null)
          body
        else
          Semantics(
            button: true,
            hint: switchHint,
            child: GestureDetector(
              key: const Key('home-hero'),
              behavior: HitTestBehavior.opaque,
              onTap: onSwitch,
              child: body,
            ),
          ),
      ],
    );
  }
}

/// Names the chart's lines once: this month, last month, the limit.
class _Legend extends StatelessWidget {
  const _Legend({required this.now, required this.compare, this.limit});

  final DateTime now;
  final bool compare;
  final Decimal? limit;

  static final _month = DateFormat('MMMM', 'en_US');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final style = AppText.legal.copyWith(color: c.fgMuted);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final grey = dark ? DarkSpectrum.gray50 : LightSpectrum.gray30;
    Widget item(Widget swatch, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: AppSpace.s6),
        Text(text, style: style),
      ],
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        key: const Key('home-chart-legend'),
        spacing: AppSpace.s16,
        runSpacing: AppSpace.s4,
        children: [
          item(_Swatch(color: c.linePrimary), _month.format(now)),
          if (compare)
            item(
              _Swatch(color: grey, dash: 4),
              _month.format(DateTime.utc(now.year, now.month - 1)),
            ),
          if (limit case final limit?)
            item(
              _Swatch(color: c.fgMuted, dash: 2, thin: true),
              l.homeLimit(Money.rm(limit)),
            ),
        ],
      ),
    );
  }
}

/// A short line sample: solid, or dashed every [dash] px.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, this.dash, this.thin = false});

  final Color color;
  final double? dash;
  final bool thin;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(16, 8),
    painter: _SwatchPainter(color, dash, thin ? 1 : 2),
  );
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.color, this.dash, this.width);

  final Color color;
  final double? dash;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = width;
    final y = size.height / 2;
    final d = dash;
    if (d == null) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      return;
    }
    // The chart's own rhythm: 4 on 4 off for last month, 2 on 3 off for the
    // limit.
    for (var x = 0.0; x < size.width; x += d + (d > 2 ? d : 3)) {
      canvas.drawLine(Offset(x, y), Offset(x + d, y), p);
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.color != color || old.dash != dash || old.width != width;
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
