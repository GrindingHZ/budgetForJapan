import 'package:bolui/core/widgets/ui/code_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

double _borderWidth(WidgetTester tester, int i) {
  final box = tester.widget<AnimatedContainer>(find.byKey(Key('code-box-$i')));
  return ((box.decoration! as BoxDecoration).border! as Border).top.width;
}

String _digit(WidgetTester tester, int i) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(Key('code-box-$i')),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  testWidgets('typing advances the focused box one at a time', (tester) async {
    await pumpUi(tester, const CodeInput());
    await tester.enterText(find.byType(TextField), '12');
    await tester.pump();

    expect(_digit(tester, 0), '1');
    expect(_digit(tester, 1), '2');
    expect(_digit(tester, 2), '');
    expect(_borderWidth(tester, 2), 2);
    expect(_borderWidth(tester, 1), 1);
  });

  testWidgets('a pasted code keeps digits only, cut to the length, and '
      'completes once', (tester) async {
    final done = <String>[];
    await pumpUi(tester, CodeInput(onCompleted: done.add));
    await tester.enterText(find.byType(TextField), '12 34-5678');
    await tester.pump();

    expect([for (var i = 0; i < 6; i++) _digit(tester, i)].join(), '123456');
    expect(done, ['123456']);
    expect(_borderWidth(tester, 5), 2);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    expect(done, ['123456']);
  });

  testWidgets('backspace clears the last box and moves focus back', (
    tester,
  ) async {
    final done = <String>[];
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpUi(
      tester,
      CodeInput(controller: controller, onCompleted: done.add),
    );
    await tester.enterText(find.byType(TextField), '123456');
    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();

    expect(_digit(tester, 5), '');
    expect(_borderWidth(tester, 5), 2);
    expect(controller.text, '12345');

    await tester.enterText(find.byType(TextField), '123459');
    expect(done, ['123456', '123459']);
  });

  testWidgets('an error turns every box red and shows the message', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const CodeInput(autofocus: false, error: 'That code is wrong'),
    );
    expect(find.text('That code is wrong'), findsOneWidget);
  });
}
