import 'package:bolui/features/budget/presentation/providers/plan_providers.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal d(String v) => Decimal.parse(v);

void main() {
  test('a change is shown as a whole percent with its direction', () {
    expect(changeOf(d('120'), d('100')), (percent: 20, up: true));
    expect(changeOf(d('80'), d('100')), (percent: 20, up: false));
  });

  test('nothing to compare with, or no change: nothing shown', () {
    expect(changeOf(d('50'), Decimal.zero), isNull);
    expect(changeOf(d('1200'), d('1200')), isNull);
    expect(changeOf(d('100.2'), d('100')), isNull);
  });
}
