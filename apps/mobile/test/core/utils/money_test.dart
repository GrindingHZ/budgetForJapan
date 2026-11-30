import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/amount_input.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/core/utils/money.dart';

Decimal d(String v) => Decimal.parse(v);

void main() {
  group('Money', () {
    test('RM and received formats', () {
      expect(Money.rm(d('12.5')), 'RM 12.50');
      expect(Money.signed(d('12.5'), received: true), '+ RM 12.50');
      expect(Money.signed(d('12.5'), received: false), 'RM 12.50');
      expect(Money.rm(d('1234567.891')), 'RM 1,234,567.89');
    });

    test('plain is the 2-place wire text, half away from zero', () {
      expect(Money.plain(d('0.005')), '0.01');
      expect(Money.plain(d('12')), '12.00');
      expect(Money.plain(d('-1.005')), '-1.01');
    });

    test('exact decimals: 0.10 + 0.20 is 0.30', () {
      expect(Money.plain(d('0.10') + d('0.20')), '0.30');
    });

    test('parse reads typed text, commas allowed', () {
      expect(Money.parse('1,234.5'), d('1234.50'));
      expect(Money.parse(''), isNull);
      expect(Money.parse('abc'), isNull);
    });
  });

  group('AmountInput (number pad, Koban rules)', () {
    String type(String keys) {
      var t = '';
      for (final k in keys.split('')) {
        t = AmountInput.press(t, k);
      }
      return t;
    }

    test('digits and one dot, two decimals at most', () {
      expect(type('12.505'), '12.50');
      expect(type('1..2'), '1.2');
    });

    test('a leading dot gets a zero and leading zeros fold', () {
      expect(type('.5'), '0.5');
      expect(type('005'), '5');
    });

    test('at most 9 whole digits', () {
      expect(type('1234567890'), '123456789');
    });

    test('backspace removes the last character', () {
      expect(AmountInput.press('12.5', AmountInput.backspace), '12.');
      expect(AmountInput.press('', AmountInput.backspace), '');
    });

    test('an empty or zero text gives no amount', () {
      expect(AmountInput.toAmount(''), isNull);
      expect(AmountInput.toAmount('0.'), isNull);
      expect(AmountInput.toAmount('0.00'), isNull);
      expect(AmountInput.toAmount('12.5'), d('12.50'));
      expect(AmountInput.fromAmount(d('0.00')), '');
      expect(AmountInput.fromAmount(d('12.50')), '12.50');
    });
  });

  group('ids', () {
    test('UUID v7: version 7, time ordered', () {
      const g = UuidV7Generator();
      final a = g.newId();
      final b = g.newId();
      expect(
        a,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(
        a.compareTo(b) <= 0 || a.substring(0, 13) == b.substring(0, 13),
        isTrue,
      );
    });
  });
}
