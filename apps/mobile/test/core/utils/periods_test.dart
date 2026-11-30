import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/periods.dart';

/// Ported from Koban periods_test. PeriodCalculator runs in MYT in BoLui (Koban
/// used the phone's local time), so the anchors are MYT instants.
void main() {
  DateTime myt(int y, int m, int d, [int h = 0, int min = 0]) =>
      Myt.instant(y, m, d, h, min);
  DateTime wall(int ms) => Myt.wallOfMs(ms);

  group('PeriodCalculator (MYT)', () {
    test('week range is Monday to Sunday', () {
      final anchor = myt(2026, 6, 24, 15, 30);
      final (start, end) = PeriodCalculator.range(
        SpendingPeriod.week,
        anchor: anchor,
      );
      expect(wall(start).weekday, DateTime.monday);
      expect(wall(end).weekday, DateTime.monday);
      expect(wall(end).difference(wall(start)).inDays, 7);
      expect(
        start <= anchor.millisecondsSinceEpoch &&
            anchor.millisecondsSinceEpoch < end,
        isTrue,
      );
    });

    test('month range is calendar month', () {
      final (start, end) = PeriodCalculator.range(
        SpendingPeriod.month,
        anchor: myt(2026, 6, 15, 12),
      );
      expect(wall(start).day, 1);
      expect(wall(start).month, DateTime.june);
      expect(wall(end).day, 1);
      expect(wall(end).month, DateTime.july);
    });

    test('Sunday 23:59 is in the old week and Monday 00:00 in the new one', () {
      final sun = myt(2026, 11, 15, 23, 59);
      final mon = myt(2026, 11, 16);
      final (start, end) = PeriodCalculator.range(
        SpendingPeriod.week,
        anchor: sun,
      );
      expect(
        sun.millisecondsSinceEpoch >= start && sun.millisecondsSinceEpoch < end,
        isTrue,
      );
      expect(mon.millisecondsSinceEpoch >= end, isTrue);
    });

    test('a MYT month starts at 16:00 UTC of the day before', () {
      final (start, end) = PeriodCalculator.rangeForMonth(2026, 10);
      expect(start, DateTime.utc(2026, 10, 31, 16).millisecondsSinceEpoch);
      expect(end, DateTime.utc(2026, 11, 30, 16).millisecondsSinceEpoch);
    });

    test('00:30 MYT on 1 Dec belongs to December, not November', () {
      final t = DateTime.utc(2026, 11, 30, 16, 30);
      expect(YearMonth.ofInstant(t), const YearMonth(2026, 12));
      expect(
        const YearMonth(2026, 11).containsMs(t.millisecondsSinceEpoch),
        isFalse,
      );
    });

    test('weeks in a month are cut to the days of the month', () {
      final weeks = PeriodCalculator.weeksInMonth(2026, 10);
      expect(weeks, hasLength(6));
      expect(
        PeriodCalculator.daysLabel(weeks.first.$1, weeks.first.$2),
        '1 Nov',
      );
      expect(
        PeriodCalculator.daysLabel(weeks.last.$1, weeks.last.$2),
        '30 Nov',
      );
      expect(weeks.last.$2, PeriodCalculator.rangeForMonth(2026, 10).$2);
    });
  });

  group('MonthNav', () {
    const current = YearMonth(2026, 10);

    test('previous crosses year boundary', () {
      expect(
        MonthNav.previous(const YearMonth(2026, 1)),
        const YearMonth(2025, 12),
      );
    });

    test('next crosses year boundary', () {
      expect(
        MonthNav.next(const YearMonth(2025, 12), current),
        const YearMonth(2026, 1),
      );
    });

    test('next is null on current month', () {
      expect(MonthNav.next(current, current), isNull);
    });

    test('next is null after current month', () {
      expect(MonthNav.next(const YearMonth(2026, 11), current), isNull);
    });

    test('label is full month name and year', () {
      expect(MonthNav.label(current), 'October 2026');
    });
  });

  group('GroupPeriodMath', () {
    DateTime day(int y, int m, int d) => DateTime.utc(y, m, d);

    test('week starts on Monday', () {
      expect(
        GroupPeriodMath.start(day(2026, 11, 12), Period.week),
        day(2026, 11, 9),
      );
      expect(
        GroupPeriodMath.start(day(2026, 11, 9), Period.week),
        day(2026, 11, 9),
      );
      expect(
        GroupPeriodMath.start(day(2026, 11, 15), Period.week),
        day(2026, 11, 9),
      );
      expect(
        GroupPeriodMath.start(day(2026, 12, 2), Period.week),
        day(2026, 11, 30),
      );
    });

    test('month starts on the first', () {
      expect(
        GroupPeriodMath.start(day(2026, 11, 30), Period.month),
        day(2026, 11, 1),
      );
    });

    test('days left counts to the next start', () {
      expect(
        GroupPeriodMath.daysLeft(Period.week, today: day(2026, 11, 12)),
        4,
      );
      expect(
        GroupPeriodMath.daysLeft(Period.week, today: day(2026, 11, 15)),
        1,
      );
      expect(
        GroupPeriodMath.daysLeft(Period.month, today: day(2026, 11, 12)),
        19,
      );
      expect(
        GroupPeriodMath.daysLeft(Period.month, today: day(2027, 2, 28)),
        1,
      );
    });

    test('Malaysia day starts at 16:00 UTC of the day before', () {
      expect(
        GroupPeriodMath.malaysiaDay(DateTime.utc(2026, 11, 8, 15, 59)),
        DateTime.utc(2026, 11, 8),
      );
      expect(
        GroupPeriodMath.malaysiaDay(DateTime.utc(2026, 11, 8, 16)),
        DateTime.utc(2026, 11, 9),
      );
      expect(
        GroupPeriodMath.malaysiaDayStartMs(DateTime.utc(2026, 11, 9)),
        DateTime.utc(2026, 11, 8, 16).millisecondsSinceEpoch,
      );
    });
  });
}
