import 'package:intl/intl.dart';

/// Malaysia time (Asia/Kuala_Lumpur): UTC+8, no daylight saving. Every day, week
/// and month boundary of the app is in MYT (0. How to read).
abstract final class Myt {
  static const Duration offset = Duration(hours: 8);

  /// The wall clock in Malaysia at [instant], as a UTC DateTime whose fields
  /// read as MYT (year, month, day, hour…).
  static DateTime wall(DateTime instant) => instant.toUtc().add(offset);

  /// The instant of the MYT wall time [y]-[m]-[d] [h]:[min].
  static DateTime instant(int y, int m, int d, [int h = 0, int min = 0]) =>
      DateTime.utc(y, m, d, h, min).subtract(offset);

  /// The instant [ms] (since 1970 UTC) as a MYT wall clock.
  static DateTime wallOfMs(int ms) =>
      wall(DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));
}

/// Spending period shown on the home screen.
enum SpendingPeriod { day, week, month }

/// Time ranges and labels for spending periods, in MYT. A port of Koban
/// `PeriodCalculator` (which used phone local time). Months in this class are
/// 0-based (0 = January), like Koban. Ranges are start-inclusive and end-exclusive.
abstract final class PeriodCalculator {
  static final _dayLabel = DateFormat('EEE, d MMM yyyy', 'en_US');
  static final _shortDate = DateFormat('d MMM', 'en_US');
  static final _monthYear = DateFormat('MMMM yyyy', 'en_US');

  /// Start and end (ms since 1970 UTC) of the MYT period that holds [anchor].
  static (int, int) range(SpendingPeriod period, {required DateTime anchor}) {
    final a = Myt.wall(anchor);
    var start = DateTime.utc(a.year, a.month, a.day);
    if (period == SpendingPeriod.week) {
      start = _alignToMonday(start);
    } else if (period == SpendingPeriod.month) {
      start = DateTime.utc(a.year, a.month, 1);
    }
    final end = switch (period) {
      SpendingPeriod.day => DateTime.utc(
        start.year,
        start.month,
        start.day + 1,
      ),
      SpendingPeriod.week => DateTime.utc(
        start.year,
        start.month,
        start.day + 7,
      ),
      SpendingPeriod.month => DateTime.utc(start.year, start.month + 1, 1),
    };
    return (_ms(start), _ms(end));
  }

  /// Start and end of a MYT month. [month0] is 0-based.
  static (int, int) rangeForMonth(int year, int month0) => (
    _ms(DateTime.utc(year, month0 + 1, 1)),
    _ms(DateTime.utc(year, month0 + 2, 1)),
  );

  /// The Monday-to-Sunday weeks that touch the month, cut to the days of the month.
  static List<(int, int)> weeksInMonth(int year, int month0) {
    final (monthStart, monthEnd) = rangeForMonth(year, month0);
    final weeks = <(int, int)>[];
    var cursor = _alignToMonday(DateTime.utc(year, month0 + 1, 1));
    while (_ms(cursor) < monthEnd) {
      final weekStart = _ms(cursor);
      final next = DateTime.utc(cursor.year, cursor.month, cursor.day + 7);
      final weekEnd = _ms(next);
      if (weekEnd > monthStart && weekStart < monthEnd) {
        weeks.add((
          weekStart < monthStart ? monthStart : weekStart,
          weekEnd > monthEnd ? monthEnd : weekEnd,
        ));
      }
      cursor = next;
    }
    return weeks;
  }

  /// "30 Nov" for one day, "2 Nov – 8 Nov" for more. The end is exclusive.
  static String daysLabel(int startMs, int endMs) {
    final first = _shortDate.format(Myt.wallOfMs(startMs));
    final last = _shortDate.format(Myt.wallOfMs(endMs - 1));
    return first == last ? first : '$first – $last';
  }

  static String weekLabel(int startMs, int endMs) =>
      'Mon ${_shortDate.format(Myt.wallOfMs(startMs))}'
      ' – '
      'Sun ${_shortDate.format(Myt.wallOfMs(endMs - 1))}';

  static String label(SpendingPeriod period, {required DateTime anchor}) =>
      switch (period) {
        SpendingPeriod.day => _dayLabel.format(Myt.wall(anchor)),
        SpendingPeriod.week => () {
          final (s, e) = range(SpendingPeriod.week, anchor: anchor);
          return weekLabel(s, e);
        }(),
        SpendingPeriod.month => _monthYear.format(Myt.wall(anchor)),
      };

  /// Label such as "October 2026". [month0] is 0-based.
  static String monthLabel(int year, int month0) =>
      _monthYear.format(DateTime.utc(year, month0 + 1, 1));

  /// Split 202610 into (2026, 9). The month in the result is 0-based.
  static (int, int) decodeYearMonth(int yearMonth) =>
      (yearMonth ~/ 100, yearMonth % 100 - 1);

  /// The MYT wall-clock date [d] (a UTC DateTime at 00:00) as its instant in ms.
  static int _ms(DateTime wallDate) =>
      wallDate.subtract(Myt.offset).millisecondsSinceEpoch;

  static DateTime _alignToMonday(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day - (d.weekday - DateTime.monday));
}

/// A year and a month. [month] is 1 to 12.
class YearMonth implements Comparable<YearMonth> {
  const YearMonth(this.year, this.month);

  /// The MYT month that holds [instant].
  factory YearMonth.ofInstant(DateTime instant) {
    final w = Myt.wall(instant);
    return YearMonth(w.year, w.month);
  }

  final int year;
  final int month;

  YearMonth plusMonths(int n) {
    final i = year * 12 + (month - 1) + n;
    return YearMonth(i ~/ 12, i % 12 + 1);
  }

  /// Start (inclusive) and end (exclusive) of this MYT month, in ms since 1970 UTC.
  (int, int) get rangeMs => PeriodCalculator.rangeForMonth(year, month - 1);

  /// True when [ms] falls in this MYT month.
  bool containsMs(int ms) {
    final (s, e) = rangeMs;
    return ms >= s && ms < e;
  }

  /// Day count of the month.
  int get days => DateTime.utc(year, month + 1, 0).day;

  @override
  int compareTo(YearMonth other) =>
      (year * 12 + month).compareTo(other.year * 12 + other.month);

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}

/// Month stepping for the Activity month bar. Next stops at the current month.
abstract final class MonthNav {
  static final _label = DateFormat('MMMM yyyy', 'en_US');

  static YearMonth previous(YearMonth m) => m.plusMonths(-1);

  static YearMonth? next(YearMonth m, YearMonth current) =>
      m.compareTo(current) >= 0 ? null : m.plusMonths(1);

  static String label(YearMonth m) =>
      _label.format(DateTime.utc(m.year, m.month));
}

/// Period of a group budget or leaderboard.
enum Period {
  week('week'),
  month('month');

  const Period(this.key);
  final String key;
}

/// Group period math in Malaysia time (fixed UTC+8, no daylight saving).
/// Days are dates: a UTC DateTime at 00:00 stands for one calendar day. (Koban)
abstract final class GroupPeriodMath {
  static const _offset = Myt.offset;

  /// The date in Malaysia at [instant], as a UTC DateTime at 00:00.
  static DateTime malaysiaDay(DateTime instant) {
    final t = instant.toUtc().add(_offset);
    return DateTime.utc(t.year, t.month, t.day);
  }

  /// The start of [day] (a date) in Malaysia, in ms since the epoch.
  static int malaysiaDayStartMs(DateTime day) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).subtract(_offset).millisecondsSinceEpoch;

  /// First day of the period that holds [day]. Week starts on Monday.
  static DateTime start(DateTime day, Period period) => period == Period.week
      ? DateTime.utc(day.year, day.month, day.day - (day.weekday - 1))
      : DateTime.utc(day.year, day.month, 1);

  /// Days from [today] to the next period start.
  static int daysLeft(Period period, {required DateTime today}) {
    final s = start(today, period);
    final next = period == Period.week
        ? DateTime.utc(s.year, s.month, s.day + 7)
        : DateTime.utc(s.year, s.month + 1, 1);
    return next
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
  }
}
