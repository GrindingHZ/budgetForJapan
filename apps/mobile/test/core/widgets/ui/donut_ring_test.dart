import 'package:bolui/core/theme/tokens.dart';
import 'package:bolui/core/widgets/ui/donut_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

DonutPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is DonutPainter,
              ),
            )
            .painter!
        as DonutPainter;

void main() {
  test('the filled share is value over max, closed at 1', () {
    expect(DonutRing.fractionOf(25, 100), 0.25);
    expect(DonutRing.fractionOf(150, 100), 1.0);
    expect(DonutRing.fractionOf(-5, 100), 0.0);
    expect(DonutRing.fractionOf(10, 0), 1.0);
    expect(DonutRing.fractionOf(10, null), 0.0);
  });

  testWidgets('under its max the ring keeps its colour and reads its label', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const DonutRing(
        value: 30,
        max: 100,
        color: Colors.blue,
        semanticLabel: 'Needs, RM 30.00 of RM 100.00',
        center: Text('30%'),
      ),
    );
    await tester.pumpAndSettle();
    final p = _painter(tester);
    expect(p.fraction, closeTo(0.3, 1e-9));
    expect(p.fill, Colors.blue);
    expect(find.text('30%'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Needs, RM 30.00 of RM 100.00'),
      findsOneWidget,
    );
  });

  testWidgets('over its max the ring closes in the negative colour', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const DonutRing(value: 130, max: 100, color: Colors.blue),
    );
    await tester.pumpAndSettle();
    final p = _painter(tester);
    final c = BoLuiColors.of(tester.element(find.byType(DonutRing)));
    expect(p.fraction, 1.0);
    expect(p.fill, c.fgNegative);
  });

  testWidgets('without a max only the track shows', (tester) async {
    await pumpUi(tester, const DonutRing(value: 30, max: null));
    await tester.pumpAndSettle();
    expect(_painter(tester).fraction, 0.0);
  });
}
