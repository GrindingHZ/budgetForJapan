import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/periods.dart';

/// Slot for the daily column chart under the Activity month summary
/// (screen-intent.md): one column per day of [month], [today] emphasised.
///
/// Integration point: draw the shared `ColumnChart` here from [spentByDay]
/// (index 0 is day 1, own transfers and received already left out) and call
/// [onDay] with the tapped day. Until then it takes no space.
class ActivityDailyChart extends StatelessWidget {
  const ActivityDailyChart({
    super.key,
    required this.month,
    required this.spentByDay,
    this.today,
    this.onDay,
  });

  final YearMonth month;
  final List<Decimal> spentByDay;

  /// Day of the month to emphasise; null when [month] is not the current one.
  final int? today;
  final ValueChanged<int>? onDay;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
