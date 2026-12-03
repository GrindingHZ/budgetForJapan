import 'package:bolui/core/utils/date_labels.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = Myt.instant(2026, 12, 3, 12);

  test('the current month starts on the 1st', () {
    expect(DateLabels.monthStart(const YearMonth(2026, 12)), '1 Dec');
  });

  test('a past month this year is just its name', () {
    expect(
      DateLabels.monthName(const YearMonth(2026, 11), now: now),
      'November',
    );
  });

  test('a month of another year says which', () {
    expect(
      DateLabels.monthName(const YearMonth(2025, 12), now: now),
      'December 2025',
    );
  });
}
