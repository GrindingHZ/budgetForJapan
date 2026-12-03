import 'package:intl/intl.dart';

import 'periods.dart';

/// Date and time text in Malaysia time.
abstract final class DateLabels {
  static final _dayTime = DateFormat('d MMM, HH:mm', 'en_US');
  static final _dayYearTime = DateFormat('d MMM yyyy, HH:mm', 'en_US');
  static final _day = DateFormat('EEE, d MMM', 'en_US');
  static final _start = DateFormat('d MMM', 'en_US');
  static final _month = DateFormat('MMMM', 'en_US');
  static final _monthYear = DateFormat('MMMM yyyy', 'en_US');

  /// "30 Nov, 14:05" (this year) or "30 Nov 2025, 14:05".
  static String dayTime(int ms, {required DateTime now}) {
    final t = Myt.wallOfMs(ms);
    final n = Myt.wall(now);
    return (t.year == n.year ? _dayTime : _dayYearTime).format(t);
  }

  /// "Mon, 30 Nov" for list headers.
  static String day(int ms) => _day.format(Myt.wallOfMs(ms));

  /// "1 Dec": the start of the current month, for "1 Dec – Now".
  static String monthStart(YearMonth m) =>
      _start.format(DateTime.utc(m.year, m.month));

  /// "November" this year, "December 2025" another year.
  static String monthName(YearMonth m, {required DateTime now}) =>
      (m.year == Myt.wall(now).year ? _month : _monthYear).format(
        DateTime.utc(m.year, m.month),
      );
}
