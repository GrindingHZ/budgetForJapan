import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/push/push_inbox.dart';
import 'package:bolui/features/notifications/presentation/widgets/push_listener.dart';

import '../../support/harness.dart';

/// TR-PSH-10: taps open the deep link; pushes in front show a snack bar.
void main() {
  late PushInbox inbox;
  late List<String> opened;

  setUp(() {
    inbox = PushInbox();
    opened = [];
  });
  tearDown(() => inbox.dispose());

  Future<void> pump(WidgetTester tester, TestApp app) => app.pump(
    tester,
    PushListener(
      onOpen: opened.add,
      child: const Scaffold(body: Text('home')),
    ),
    extra: [pushInboxProvider.overrideWithValue(inbox)],
  );

  appTest('a tapped push opens its route', (tester, app) async {
    await pump(tester, app);
    inbox.addOpened(const PushMessage({'type': 'new_post', 'id': 'p1'}));
    await tester.pump();
    expect(opened, ['/posts/p1']);
  });

  appTest('a tap that started the app opens after the first frame', (
    tester,
    app,
  ) async {
    inbox.addOpened(
      const PushMessage({'type': 'insight_ready', 'id': '2026-10'}),
    );
    await pump(tester, app);
    await tester.pump();
    expect(opened, ['/me/insights/2026-10']);
  });

  appTest('a push in front shows a snack bar with Open', (tester, app) async {
    await pump(tester, app);
    inbox.addForeground(
      const PushMessage(
        {'type': 'join_request', 'id': 'g1'},
        title: 'Office Lunch',
        body: 'Farah asked to join Office Lunch',
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Office Lunch · Farah asked to join Office Lunch'),
      findsOneWidget,
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(opened, ['/groups/g1']);
  });

  appTest('an unknown push in front shows text without Open', (
    tester,
    app,
  ) async {
    await pump(tester, app);
    inbox.addForeground(const PushMessage({'type': 'promo'}));
    await tester.pumpAndSettle();
    expect(find.text('New notification'), findsOneWidget);
    expect(find.text('Open'), findsNothing);
  });
}
