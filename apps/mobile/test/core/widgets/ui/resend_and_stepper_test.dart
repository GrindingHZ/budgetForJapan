import 'package:bolui/core/widgets/ui/app_stepper.dart';
import 'package:bolui/core/widgets/ui/resend_code_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

void main() {
  testWidgets('ResendCodePill counts down, then resends and restarts', (
    tester,
  ) async {
    var sent = 0;
    await pumpUi(tester, ResendCodePill(seconds: 3, onResend: () => sent++));
    expect(find.text('Resend code in 3s'), findsOneWidget);

    await tester.tap(find.byType(ResendCodePill));
    expect(sent, 0);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Resend code in 2s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Resend code'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Resend code'), findsOneWidget);

    await tester.tap(find.byType(ResendCodePill));
    await tester.pump();
    expect(sent, 1);
    expect(find.text('Resend code in 3s'), findsOneWidget);
  });

  testWidgets('AppStepper shows a check for done steps and numbers for the '
      'rest', (tester) async {
    await pumpUi(
      tester,
      const AppStepper(
        steps: [
          AppStep(title: 'Verify email', state: AppStepState.done),
          AppStep(title: 'Allow access', state: AppStepState.current),
          AppStep(title: 'Pick apps', state: AppStepState.todo),
        ],
      ),
    );

    expect(find.byKey(const Key('step-0-done')), findsOneWidget);
    expect(find.byKey(const Key('step-1-current')), findsOneWidget);
    expect(find.byKey(const Key('step-2-todo')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('step-0-done')),
        matching: find.byType(Icon),
      ),
      findsOneWidget,
    );
    expect(find.text('1'), findsNothing);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Current step')), findsOneWidget);
  });
}
