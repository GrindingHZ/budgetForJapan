import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/capture/domain/rules/payment_rules.dart';
import 'package:bolui/features/payments/domain/entities/payment.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/settings/domain/dev_tools/sample_notifications.dart';
import 'package:bolui/features/settings/domain/dev_tools/sample_year.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

/// 30 Nov 2026 12:00 MYT, like the widget tests.
final _now = DateTime.utc(2026, 11, 30, 4).millisecondsSinceEpoch;

List<Payment> _year({int? nowMs}) =>
    SampleYear().generate(nowMs: nowMs ?? _now, ids: SequentialIdGenerator());

int _month(Payment p) => Myt.wallOfMs(p.paidAt).month;

double _sum(Iterable<Payment> ps) =>
    ps.fold(Decimal.zero, (s, p) => s + p.amount).toDouble();

Iterable<Payment> _spent(List<Payment> ps, int month, String category) =>
    ps.where(
      (p) =>
          _month(p) == month &&
          p.type == PaymentType.spent &&
          !p.ownTransfer &&
          p.categoryId == category,
    );

void main() {
  final year = _year();

  test('covers 1 January 2026 up to now, never later, oldest first', () {
    final start = Myt.instant(2026, 1, 1).millisecondsSinceEpoch;
    expect(year.length, greaterThan(1000));
    expect(year.first.paidAt, greaterThanOrEqualTo(start));
    expect(year.every((p) => p.paidAt >= start && p.paidAt <= _now), isTrue);
    for (var i = 1; i < year.length; i++) {
      expect(year[i].paidAt, greaterThanOrEqualTo(year[i - 1].paidAt));
    }
    // Mid-month: nothing after the moment it runs.
    final midMay = Myt.instant(2026, 5, 14, 9, 30).millisecondsSinceEpoch;
    final partial = _year(nowMs: midMay);
    expect(partial.every((p) => p.paidAt <= midMay), isTrue);
    expect(partial.map(_month).toSet(), {1, 2, 3, 4, 5});
  });

  test('is the same every time, and each month the same whenever it runs', () {
    String shape(Payment p) => '${p.paidAt}|${p.amount}|${p.dedupKey}';
    expect(_year().map(shape), year.map(shape));
    final inJune = _year(
      nowMs: Myt.instant(2026, 7, 1).millisecondsSinceEpoch,
    ).where((p) => _month(p) == 3).map(shape);
    expect(inJune, year.where((p) => _month(p) == 3).map(shape));
  });

  test('every payment is new, tagged and in a default category', () {
    expect(year.map((p) => p.dedupKey).toSet(), hasLength(year.length));
    expect(year.map((p) => p.id).toSet(), hasLength(year.length));
    expect(
      year.every((p) => p.dedupKey.startsWith(SampleYear.dedupPrefix)),
      isTrue,
    );
    const ids = {
      'food',
      'groceries',
      'transport',
      'bills',
      'shopping',
      'savings',
      'income',
      'refund',
    };
    for (final p in year) {
      if (p.ownTransfer) {
        expect(p.categoryId, isNull);
      } else {
        expect(ids, contains(p.categoryId), reason: '$p');
      }
      expect(p.amount, greaterThan(Decimal.zero));
      expect(p.synced, isFalse);
    }
  });

  test('notification payments read back like real captures', () {
    final captured = year.where((p) => p.source == PaymentSource.notification);
    expect(captured.length, greaterThan(year.length * 0.9));
    for (final p in captured) {
      expect(p.rawNotificationText, isNotNull);
      final m =
          PaymentRules.match(p.sourcePackage!, p.rawNotificationText!)
              as Matched;
      expect(m.expense.amount, p.amount, reason: p.rawNotificationText);
      expect(
        m.expense.merchant,
        p.counterpartyName,
        reason: p.rawNotificationText,
      );
    }
    expect(
      year.map((p) => p.sourcePackage).toSet(),
      containsAll([SampleApps.mae, SampleApps.tng, SampleApps.grab]),
    );
    expect(year.where((p) => p.source == PaymentSource.manual), isNotEmpty);
  });

  test('salary of RM 4,000 on the 25th each month, side income in some', () {
    final sideMonths = <int>{};
    for (var m = 1; m <= 11; m++) {
      final income = year.where(
        (p) => _month(p) == m && p.categoryId == 'income',
      );
      final salary = income.where((p) => p.counterpartyName == 'UPSHOT CARDS');
      expect(salary, hasLength(1), reason: 'month $m');
      expect(salary.single.amount, Decimal.parse('4000'));
      expect(Myt.wallOfMs(salary.single.paidAt).day, 25);
      for (final p in income) {
        expect(p.type, PaymentType.received);
      }
      final side = income.where(
        (p) => p.counterpartyName == 'GREENSHEART SDN BHD',
      );
      expect(side.length, lessThanOrEqualTo(1));
      if (side.isNotEmpty) {
        sideMonths.add(m);
        final a = side.single.amount.toDouble();
        expect(a, inInclusiveRange(500, 1500));
        expect(a % 50, 0);
      }
    }
    expect(sideMonths, isNotEmpty);
    expect(sideMonths.length, lessThan(11));
  });

  test(
    'each full month has rent, food near RM 1,200 and a believable rest',
    () {
      for (var m = 1; m <= 11; m++) {
        final rent = _spent(
          year,
          m,
          'bills',
        ).where((p) => p.counterpartyName == SampleParties.landlord);
        expect(rent.single.amount, Decimal.parse('600'), reason: 'month $m');
        expect(_sum(_spent(year, m, 'bills')), inInclusiveRange(640, 670));
        expect(_sum(_spent(year, m, 'food')), inInclusiveRange(1050, 1400));
        expect(_sum(_spent(year, m, 'groceries')), inInclusiveRange(120, 400));
        expect(_sum(_spent(year, m, 'transport')), inInclusiveRange(50, 300));
        expect(_sum(_spent(year, m, 'shopping')), inInclusiveRange(20, 500));
        expect(_sum(_spent(year, m, 'savings')), inInclusiveRange(600, 900));
        final spent = year.where(
          (p) =>
              _month(p) == m && p.type == PaymentType.spent && !p.ownTransfer,
        );
        expect(_sum(spent), inInclusiveRange(2500, 3600), reason: 'month $m');
      }
    },
  );

  test('friends pay their share back after a bill, as Refunds', () {
    final refunds = year.where((p) => p.categoryId == 'refund').toList();
    expect(refunds, isNotEmpty);
    for (final r in refunds) {
      expect(r.type, PaymentType.received);
      expect(SampleFriends.all, contains(r.counterpartyName));
      // A meal or ride the user paid, at most two days before.
      final bill = year.where(
        (p) =>
            p.type == PaymentType.spent &&
            {'food', 'transport'}.contains(p.categoryId) &&
            p.paidAt < r.paidAt &&
            r.paidAt - p.paidAt <= const Duration(hours: 49).inMilliseconds &&
            p.amount >= r.amount,
      );
      expect(bill, isNotEmpty, reason: '$r');
    }
    // All five friends show up, and the user pays friends back too.
    expect(
      refunds.map((r) => r.counterpartyName).toSet(),
      SampleFriends.all.toSet(),
    );
    final paidBack = year.where(
      (p) =>
          p.type == PaymentType.spent &&
          SampleFriends.all.contains(p.counterpartyName),
    );
    expect(paidBack, isNotEmpty);
    expect(paidBack.every((p) => p.categoryId == 'food'), isTrue);
  });

  test('TNG reloads are own transfers, never spending', () {
    final reloads = year.where((p) => p.ownTransfer);
    expect(reloads, isNotEmpty);
    for (final p in reloads) {
      expect(p.rawNotificationText, contains('reloaded'));
    }
  });
}
