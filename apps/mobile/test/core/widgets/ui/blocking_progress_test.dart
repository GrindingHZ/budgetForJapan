import 'dart:async';

import 'package:bolui/core/widgets/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

void main() {
  testWidgets('covers the app while the task runs and follows its status', (
    tester,
  ) async {
    final gate = Completer<int>();
    final status = ValueNotifier(
      const ProgressStatus('Deleting your data', detail: 'Step one'),
    );
    late Future<int> result;
    await pumpUi(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => result = runWithBlockingProgress(
            context,
            status: status,
            task: () => gate.future,
          ),
          child: const Text('Go'),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('blocking-progress-spinner')), findsOneWidget);
    expect(find.text('Deleting your data'), findsOneWidget);
    expect(find.text('Step one'), findsOneWidget);

    status.value = const ProgressStatus(
      'Adding',
      detail: '420 of 1,380',
      fraction: 420 / 1380,
    );
    await tester.pump();
    expect(find.byKey(const Key('blocking-progress-spinner')), findsNothing);
    expect(find.byKey(const Key('blocking-progress-bar')), findsOneWidget);
    expect(find.text('420 of 1,380'), findsOneWidget);

    // Back does nothing; the button below cannot be tapped.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byKey(const Key('blocking-progress-bar')), findsOneWidget);
    expect(find.text('Go').hitTestable(), findsNothing);

    gate.complete(7);
    await tester.pumpAndSettle();
    expect(await result, 7);
    expect(find.byKey(const Key('blocking-progress-bar')), findsNothing);
    expect(find.text('Go').hitTestable(), findsOneWidget);
  });

  testWidgets('goes away and passes the error on when the task fails', (
    tester,
  ) async {
    final gate = Completer<void>();
    Object? error;
    await pumpUi(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              runWithBlockingProgress<void>(
                context,
                status: ValueNotifier(const ProgressStatus('Working')),
                task: () => gate.future,
              ).catchError((Object e) {
                error = e;
              }),
          child: const Text('Go'),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('blocking-progress-spinner')), findsOneWidget);
    gate.completeError(StateError('no'));
    await tester.pumpAndSettle();
    expect(error, isA<StateError>());
    expect(find.byKey(const Key('blocking-progress-spinner')), findsNothing);
  });
}
