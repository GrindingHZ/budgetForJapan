import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/ui/ui.dart';

/// The month's spending per day under the Activity summary (screen-intent.md):
/// one column per day, today emphasised; tapping a day reads it out above.
class ActivityDailyChart extends StatefulWidget {
  const ActivityDailyChart({
    super.key,
    required this.month,
    required this.spentByDay,
    this.today,
    this.onDay,
  });

  final YearMonth month;

  /// Index 0 is day 1; own transfers and received are already left out.
  final List<Decimal> spentByDay;

  /// Day of the month to emphasise; null when [month] is not the current one.
  final int? today;
  final ValueChanged<int>? onDay;

  @override
  State<ActivityDailyChart> createState() => _ActivityDailyChartState();
}

class _ActivityDailyChartState extends State<ActivityDailyChart> {
  static final _date = DateFormat('EEE, d MMM', 'en_US');

  int? _selected;

  @override
  void didUpdateWidget(ActivityDailyChart old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.spentByDay;
    if (days.every((d) => d == Decimal.zero)) return const SizedBox.shrink();
    final c = context.colors;
    final l = context.l10n;
    final selected = _selected;
    final shown = selected ?? 0;
    String dayText(int i) => _date.format(
      DateTime.utc(widget.month.year, widget.month.month, i + 1),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s16,
        AppSpace.gutter,
        AppSpace.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Visibility(
            visible: selected != null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(
              l.activityChartDay(dayText(shown), Money.rm(days[shown])),
              style: AppText.label2.copyWith(color: c.fgMuted),
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          ColumnChart(
            key: const Key('activity-daily-chart'),
            height: 96,
            values: [for (final d in days) d.toDouble()],
            labels: [for (var i = 0; i < days.length; i++) '${i + 1}'],
            labelEvery: 7,
            valueLabel: (i) => '${dayText(i)}: ${Money.rm(days[i])}',
            emphasis: widget.today == null ? null : widget.today! - 1,
            selected: selected,
            onSelected: (i) {
              setState(() => _selected = i == _selected ? null : i);
              widget.onDay?.call(i + 1);
            },
          ),
        ],
      ),
    );
  }
}
