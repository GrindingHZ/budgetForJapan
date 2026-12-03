import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/core/widgets/server_notice_banner.dart';

import '../../support/harness.dart';

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int n = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const Key('counter'),
    onPressed: () => setState(() => n++),
    child: Text('count $n'),
  );
}

void main() {
  appTest('a banner showing or hiding keeps the app below it alive', (
    tester,
    app,
  ) async {
    await app.pump(tester, const ServerNoticeBanner(child: _Counter()));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ServerNoticeBanner)),
    );
    await tester.tap(find.byKey(const Key('counter')));
    await tester.pump();
    expect(find.text('count 1'), findsOneWidget);

    container.read(clockSkewProvider.notifier).set(true);
    await tester.pump();
    expect(find.byKey(const Key('banner-clock')), findsOneWidget);
    expect(find.text('count 1'), findsOneWidget);

    container.read(upgradeRequiredProvider.notifier).set(true);
    container.read(clockSkewProvider.notifier).set(false);
    await tester.pump();
    expect(find.byKey(const Key('banner-upgrade')), findsOneWidget);
    expect(find.text('count 1'), findsOneWidget);

    container.read(upgradeRequiredProvider.notifier).set(false);
    await tester.pump();
    expect(find.byKey(const Key('banner-upgrade')), findsNothing);
    expect(find.text('count 1'), findsOneWidget);
  });
}
