import 'dart:math';

import 'package:bolui/features/capture/domain/rules/payment_rules.dart';
import 'package:bolui/features/capture/domain/rules/types.dart';
import 'package:bolui/features/settings/domain/dev_tools/sample_notifications.dart';
import 'package:bolui/features/settings/domain/dev_tools/waiting_pool.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the pool holds 100 different notifications', () {
    expect(WaitingPool.all, hasLength(100));
    expect(
      WaitingPool.all.map((n) => '${n.packageName}|${n.text}').toSet(),
      hasLength(100),
    );
    expect(WaitingPool.all.map((n) => n.packageName).toSet(), {
      SampleApps.mae,
      SampleApps.tng,
      SampleApps.grab,
    });
  });

  test('every one reads as a payment with an amount and a name', () {
    for (final n in WaitingPool.all) {
      final m = PaymentRules.match(n.packageName, n.text, title: n.title);
      expect(m, isA<Matched>(), reason: n.text);
      final e = (m as Matched).expense;
      expect(e.amount, greaterThan(Decimal.zero), reason: n.text);
      expect(e.merchant, isNotNull, reason: n.text);
      // All but the wallet reloads are read by an exact app rule.
      if (!n.text.contains('reloaded')) {
        expect(m.format, CaptureFormat.known, reason: n.text);
      }
    }
  });

  test('it covers Grab, mamak, KK Mart, rent, CelcomDigi and the friends', () {
    final texts = WaitingPool.all.map((n) => n.text).join('\n');
    for (final s in [
      'Grab ride',
      'GrabFood',
      SampleShops.nasiKandar,
      SampleShops.kkMart,
      SampleShops.tealive,
      SampleShops.celcomDigi,
      SampleShops.shopee,
      'ROOM RENT',
      ...SampleFriends.all,
    ]) {
      expect(texts, contains(s));
    }
  });

  test('a pick is 3 to 5 different notifications', () {
    final sizes = <int>{};
    for (var seed = 0; seed < 200; seed++) {
      final picked = WaitingPool.pick(Random(seed));
      sizes.add(picked.length);
      expect(picked.length, inInclusiveRange(3, 5));
      expect(picked.toSet(), hasLength(picked.length));
    }
    expect(sizes, {3, 4, 5});
  });
}
