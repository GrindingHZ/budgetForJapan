import 'package:bolui/core/widgets/ui/column_chart.dart';
import 'package:bolui/core/widgets/ui/meter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

class _Picker extends StatefulWidget {
  const _Picker({required this.picks});

  final List<int> picks;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  int? selected;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    child: ColumnChart(
      values: const [10, 40, 0, 25, 30, 20],
      labels: const ['May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct'],
      valueLabel: (i) => 'RM ${[10, 40, 0, 25, 30, 20][i]}.00',
      emphasis: 5,
      selected: selected,
      onSelected: (i) {
        widget.picks.add(i);
        setState(() => selected = i);
      },
    ),
  );
}

void main() {
  group('ColumnChart', () {
    testWidgets(
      'each column reads as "label: value"; the emphasis is selected',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpUi(tester, Center(child: _Picker(picks: [])));
        expect(find.bySemanticsLabel('Jun: RM 40.00'), findsOneWidget);
        expect(find.bySemanticsLabel('Jul: RM 0.00'), findsOneWidget);
        expect(
          tester.getSemantics(find.bySemanticsLabel('Oct: RM 20.00')),
          isSemantics(isSelected: true, isButton: true, hasTapAction: true),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('May: RM 10.00')),
          isSemantics(isSelected: false, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      },
    );

    testWidgets('a tap selects the column under it and calls back', (
      tester,
    ) async {
      final picks = <int>[];
      await pumpUi(tester, Center(child: _Picker(picks: picks)));
      final box = tester.getRect(find.byType(ColumnChart));
      // Six slots of 50 px: the second one.
      await tester.tapAt(Offset(box.left + 75, box.top + 40));
      await tester.pump();
      expect(picks, [1]);
    });

    testWidgets('a drag across calls back once per column it reaches', (
      tester,
    ) async {
      final picks = <int>[];
      await pumpUi(tester, Center(child: _Picker(picks: picks)));
      final box = tester.getRect(find.byType(ColumnChart));
      final g = await tester.startGesture(Offset(box.left + 10, box.top + 40));
      for (var x = 10.0; x <= 290; x += 10) {
        await g.moveTo(Offset(box.left + x, box.top + 40));
        await tester.pump();
      }
      await g.up();
      expect(picks.first, 0);
      expect(picks.last, 5);
      expect(picks.toSet().length, picks.length);
    });

    testWidgets('the screen-reader tap selects too, in dark', (tester) async {
      final semantics = tester.ensureSemantics();
      final picks = <int>[];
      await pumpUi(tester, Center(child: _Picker(picks: picks)), dark: true);
      tester.semantics.tap(find.semantics.byLabel('Aug: RM 25.00'));
      await tester.pump();
      expect(picks, [3]);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Aug: RM 25.00')),
        isSemantics(isSelected: true, isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });

  group('MeterBar and SegmentedBar', () {
    testWidgets('read their label and draw in light and dark', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final dark in [false, true]) {
        await pumpUi(
          tester,
          const Column(
            children: [
              MeterBar(
                value: 1600,
                max: 1500,
                target: 1200,
                semanticLabel: 'Needs: RM 1,600 of RM 1,500',
              ),
              SegmentedBar(
                total: 4500,
                targets: [2250, 3600],
                segments: [
                  BarSegment(
                    value: 2000,
                    color: Colors.indigo,
                    label: 'Needs RM 2,000',
                  ),
                  BarSegment(
                    value: 700,
                    color: Colors.orange,
                    label: 'Wants RM 700',
                  ),
                  BarSegment(value: 0, color: Colors.teal, label: 'Saved RM 0'),
                ],
              ),
            ],
          ),
          dark: dark,
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('Needs: RM 1,600 of RM 1,500'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Needs RM 2,000, Wants RM 700, Saved RM 0'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
      semantics.dispose();
    });
  });
}
