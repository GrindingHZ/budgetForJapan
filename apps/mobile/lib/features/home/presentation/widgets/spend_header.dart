import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/slide_switcher.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../budget/domain/rules/spend_allowance.dart';
import '../providers/home_providers.dart';

/// Home's hero: "Left to spend" (the month's limit less what was spent) or
/// "Spent this month"; a tap on the figure swaps them and the choice is kept. Under it the
/// chart for the figure shown: spent against the limit as one bar with today
/// marked, or this month's running total against last month's (grey dashed)
/// to scrub. The round button hides the chart.
class SpendHeader extends ConsumerStatefulWidget {
  const SpendHeader({super.key});

  @override
  ConsumerState<SpendHeader> createState() => _SpendHeaderState();
}

class _SpendHeaderState extends ConsumerState<SpendHeader> {
  int? _scrub;
  bool _collapsed = false;

  static final _day = DateFormat('d MMM', 'en_US');

  void _switchTo(HomeHero mode) {
    ref.read(homeHeroProvider.notifier).set(mode);
    ref.read(homeSwitchHintProvider.notifier).tapped();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final overview = ref.watch(spendOverviewProvider).value;
    final allowanceAsync = ref.watch(homeAllowanceProvider);
    final saved = ref.watch(homeHeroProvider);
    final hint = ref.watch(homeSwitchHintProvider).value ?? false;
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
    final scrub = _scrub;
    final at =
        mode == HomeHero.spent && scrub != null && scrub < o.values.length
        ? scrub
        : null;

    final String label;
    final String amount;
    Color? amountColor;

    if (at != null) {
      label = l.homeSpentBy(_day.format(o.days[at]));
      amount = Money.rm(_dec(o.values[at]));
    } else if (mode == HomeHero.left) {
      final a = allowance!;
      label = a.over ? l.homeOverLimit : l.homeLeftToSpend;
      amount = Money.rm(a.over ? -a.left : a.left);
      if (a.over) amountColor = c.fgNegative;
    } else {
      label = l.homeSpentThisMonth;
      amount = Money.rm(o.total);
    }

    final canSwitch = allowance != null && at == null;
    final showChart = !_collapsed && o.hasPayments;
    final Widget chart;
    if (mode == HomeHero.left) {
      final wall = Myt.wall(ref.watch(clockProvider).now());
      final days = DateTime.utc(wall.year, wall.month + 1, 0).day;
      chart = _AllowanceBar(
        key: const Key('home-allowance'),
        allowance: allowance!,
        today: wall.day / days,
      );
    } else if (o.total == Decimal.zero) {
      chart = Align(
        key: const Key('home-chart-empty'),
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          l.homeNothingSpent,
          style: AppText.label2.copyWith(color: c.fgMuted),
        ),
      );
    } else {
      chart = Column(
        key: const Key('home-chart'),
        children: [
          LineChart(
            values: o.values,
            stepped: true,
            slots: o.slots,
            compare: o.compare,
            onScrub: (i) => setState(() => _scrub = i),
          ),
          const SizedBox(height: AppSpace.s8),
          _Ends(
            start: o.days.first,
            end: o.days.first.add(Duration(days: o.slots - 1)),
          ),
        ],
      );
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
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
                  amountColor: amountColor,
                  hint: canSwitch && hint,
                  onHintDone: () =>
                      ref.read(homeSwitchHintProvider.notifier).done(),
                  switchHint: canSwitch
                      ? (mode == HomeHero.left
                            ? l.homeShowSpent
                            : l.homeShowLeft)
                      : null,
                  onSwitch: canSwitch
                      ? () => _switchTo(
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
          duration: still ? Duration.zero : AppMotion.moderate2,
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
                  child: AnimatedSwitcher(
                    duration: still ? Duration.zero : AppMotion.moderate2,
                    switchInCurve: AppMotion.global,
                    switchOutCurve: AppMotion.global,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, ?current],
                    ),
                    child: chart,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  static Decimal _dec(double v) => Decimal.parse(v.toStringAsFixed(2));
}

/// Left to spend as one bar: spent against the limit, with today's share of
/// the month as a tick, so a fill past it is spending ahead of the month.
class _AllowanceBar extends StatelessWidget {
  const _AllowanceBar({
    super.key,
    required this.allowance,
    required this.today,
  });

  final SpendAllowance allowance;

  /// Today's share of the month, 0…1.
  final double today;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final a = allowance;
    final limit = a.limit.toDouble();
    final spent = a.spent.toDouble();
    final max = limit > 0 ? limit : (spent > 0 ? spent : 1.0);
    final style = AppText.money(AppText.label2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.homeAllowanceSpent(Money.rm(a.spent)),
                  style: style.copyWith(color: c.fg),
                ),
              ),
              Text(
                l.homeAllowanceLimit(Money.rm(a.limit)),
                style: style.copyWith(color: c.fgMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        MeterBar(
          value: spent,
          max: max,
          target: max * today.clamp(0.0, 1.0),
          color: a.over ? c.fgNegative : c.bgPrimary,
          height: AppSpace.s12,
          semanticLabel: l.homeSpentOfLimit(
            Money.rm(a.spent),
            Money.rm(a.limit),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        ExcludeSemantics(
          child: Align(
            alignment: AlignmentDirectional(today.clamp(0.0, 1.0) * 2 - 1, 0),
            child: Text(
              l.homeToday,
              style: AppText.legal.copyWith(color: c.fgMuted),
            ),
          ),
        ),
      ],
    );
  }
}

/// The balance block, Coinbase style: a muted label saying what the figure
/// is and the large amount. When there are two figures a tap anywhere on it
/// swaps them (the pair slides), and a hand shows that it can be tapped.
class _Hero extends StatelessWidget {
  const _Hero({
    super.key,
    required this.shows,
    required this.label,
    required this.amount,
    this.amountColor,
    this.hint = false,
    this.onHintDone,
    this.switchHint,
    this.onSwitch,
  });

  /// Which figure this is; a change slides the new one in.
  final String shows;
  final String label;
  final String amount;
  final Color? amountColor;

  /// Plays the hand over the figure.
  final bool hint;
  final VoidCallback? onHintDone;
  final String? switchHint;
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final figure = Column(
      key: ValueKey(shows),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label2.copyWith(color: c.fgMuted)),
        const SizedBox(height: AppSpace.s2),
        Text(
          amount,
          style: AppText.amountLarge.copyWith(color: amountColor ?? c.fg),
        ),
      ],
    );
    final body = SlideSwitcher(child: figure);
    if (onSwitch == null) return body;
    return Semantics(
      button: true,
      hint: switchHint,
      child: GestureDetector(
        key: const Key('home-hero'),
        behavior: HitTestBehavior.opaque,
        onTap: onSwitch,
        child: TapHint(
          key: const Key('home-switch-hint'),
          active: hint,
          // Over the amount, toward its end.
          alignment: const AlignmentDirectional(-0.2, 0.2),
          onDone: onHintDone,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: body,
          ),
        ),
      ),
    );
  }
}

/// The first and last day of the month under the chart's baseline.
class _Ends extends StatelessWidget {
  const _Ends({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  static final _day = DateFormat('d MMM', 'en_US');

  @override
  Widget build(BuildContext context) {
    final style = AppText.legal.copyWith(color: context.colors.fgMuted);
    return Row(
      key: const Key('home-chart-ends'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(_day.format(start), style: style),
        Text(_day.format(end), style: style),
      ],
    );
  }
}
