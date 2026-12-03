import 'package:bolui/core/di/app_state.dart';
import 'package:bolui/core/di/providers.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/budget/presentation/providers/plan_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a refresh after a month boundary moves the current month on', () {
    final clock = FixedClock(Myt.instant(2026, 11, 30, 23, 50));
    final c = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(clock)],
    );
    addTearDown(c.dispose);
    expect(c.read(currentMonthProvider), const YearMonth(2026, 11));

    clock.advance(const Duration(minutes: 5));
    c.read(calendarMonthProvider.notifier).refresh();
    expect(c.read(currentMonthProvider), const YearMonth(2026, 11));

    clock.advance(const Duration(minutes: 10));
    c.read(calendarMonthProvider.notifier).refresh();
    expect(c.read(currentMonthProvider), const YearMonth(2026, 12));
  });
}
