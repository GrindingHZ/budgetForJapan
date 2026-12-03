import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/insights/domain/rules/month_spending.dart';
import 'package:bolui/features/insights/presentation/providers/insights_providers.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/harness.dart';
import '../../support/seed.dart';

Decimal d(String s) => Decimal.parse(s);

/// [h]:00 MYT on the day.
int _at(int y, int m, int day, [int h = 12]) =>
    DateTime.utc(y, m, day, h - 8).millisecondsSinceEpoch;

void main() {
  group('SpendChange.of', () {
    test('spending down: the difference is negative and the percent whole', () {
      final c = SpendChange.of(d('1800.00'), d('2000.00'))!;
      expect(c.difference, d('-200.00'));
      expect(c.percent, 10);
      expect(c.up, isFalse);
      expect(c.flat, isFalse);
    });

    test('spending up rounds half a percent up', () {
      // 12.5% more.
      final c = SpendChange.of(d('112.50'), d('100.00'))!;
      expect(c.up, isTrue);
      expect(c.percent, 13);
      // 12.49% more.
      expect(SpendChange.of(d('112.49'), d('100.00'))!.percent, 12);
    });

    test('under half a percent is flat', () {
      final c = SpendChange.of(d('1004.00'), d('1000.00'))!;
      expect(c.percent, 0);
      expect(c.flat, isTrue);
    });

    test('nothing to compare with when the month before had no spending', () {
      expect(SpendChange.of(d('50.00'), Decimal.zero), isNull);
    });

    test('from nothing to nothing spent this month is 100% less', () {
      final c = SpendChange.of(Decimal.zero, d('80.00'))!;
      expect(c.percent, 100);
      expect(c.up, isFalse);
    });
  });

  appTest('spending per MYT month follows the Home rule', (tester, app) async {
    await seedPayment(app.db, 'a', amount: '100.00', paidAt: _at(2026, 10, 3));
    await seedPayment(
      app.db,
      'b',
      amount: '20.00',
      categoryId: 'food',
      paidAt: _at(2026, 10, 31, 23),
    );
    // 1 Nov 00:30 MYT is still 31 Oct in UTC: it counts in November.
    await seedPayment(
      app.db,
      'n',
      amount: '7.00',
      paidAt: _at(2026, 11, 1, 0) + 30 * 60 * 1000,
    );
    // Not spending: moved to savings, own transfer, received, uncategorised
    // spending counts.
    await seedPayment(
      app.db,
      's',
      amount: '500.00',
      categoryId: 'savings',
      paidAt: _at(2026, 10, 4),
    );
    await seedPayment(
      app.db,
      'o',
      amount: '300.00',
      ownTransfer: true,
      paidAt: _at(2026, 10, 5),
    );
    await seedPayment(
      app.db,
      'r',
      amount: '900.00',
      type: 'received',
      categoryId: 'income',
      paidAt: _at(2026, 10, 1),
    );
    await seedPayment(
      app.db,
      'u',
      amount: '3.00',
      categoryId: null,
      paidAt: _at(2026, 10, 6),
    );
    final c = app.container();
    final sub = c.listen(monthSpendingProvider, (_, _) {});
    addTearDown(sub.close);
    Map<YearMonth, Decimal>? value;
    for (var i = 0; i < 20 && value == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      value = c.read(monthSpendingProvider).value;
    }
    expect(value, {
      const YearMonth(2026, 10): d('123.00'),
      const YearMonth(2026, 11): d('7.00'),
    });
  });
}
