import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/social/presentation/social_screen.dart';

import '../../support/harness.dart';

void main() {
  Widget social({String? tab}) => SocialScreen(
    tab: tab,
    feed: const Text('feed body'),
    friends: const Text('friends body'),
    groups: const Text('groups body'),
  );

  appTest('the segmented tabs switch Feed / Friends / Groups', (
    tester,
    app,
  ) async {
    await app.pump(tester, social());
    await tester.pumpAndSettle();
    expect(find.text('feed body'), findsOneWidget);
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    expect(find.text('groups body'), findsOneWidget);
    expect(find.text('feed body'), findsNothing);
  });

  appTest('?tab=requests opens Friends and a swipe follows in the tabs', (
    tester,
    app,
  ) async {
    await app.pump(tester, social(tab: 'requests'));
    await tester.pumpAndSettle();
    expect(find.text('friends body'), findsOneWidget);
    await tester.fling(find.text('friends body'), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('groups body'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Groups')),
      containsSemantics(isSelected: true),
    );
  });
}
