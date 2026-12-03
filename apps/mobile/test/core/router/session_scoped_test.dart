import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/router/session_scoped.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _User extends SessionUserId {
  @override
  String? build() => 'user-1';

  void set(String? id) => state = id;
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int n = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => n++),
    child: Text('$n', textDirection: TextDirection.ltr),
  );
}

void main() {
  testWidgets('widget state starts over when the account changes', (
    tester,
  ) async {
    final user = _User();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionUserIdProvider.overrideWith(() => user)],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SessionScoped(child: _Counter()),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    user.set('user-1');
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    user.set(null);
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
  });
}
