import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/di/slots.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/home/presentation/screens/home_screen.dart';
import 'package:bolui/features/insights/presentation/providers/insights_providers.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';

import '../../support/harness.dart';
import '../../support/seed.dart';
import '../insights/insights_fakes.dart';

int _at(int y, int m, int d) => Myt.instant(y, m, d, 12).millisecondsSinceEpoch;

Finder _inHeader(String text) => find.descendant(
  of: find.byKey(const Key('home-spent')),
  matching: find.text(text),
);

void main() {
  appTest(
    'Spent this month counts like Spending in the plan and compares with last month',
    (tester, app) async {
      await seedPayment(
        app.db,
        'a',
        amount: '100.00',
        paidAt: _at(2026, 11, 3),
      );
      await seedPayment(
        app.db,
        'b',
        amount: '20.00',
        categoryId: 'food',
        paidAt: _at(2026, 11, 27),
      );
      // Not spending: moved to savings, own transfer, received.
      await seedPayment(
        app.db,
        's',
        amount: '500.00',
        categoryId: 'savings',
        paidAt: _at(2026, 11, 4),
      );
      await seedPayment(
        app.db,
        'o',
        amount: '300.00',
        ownTransfer: true,
        paidAt: _at(2026, 11, 5),
      );
      await seedPayment(
        app.db,
        'r',
        amount: '900.00',
        type: 'received',
        categoryId: 'income',
        paidAt: _at(2026, 11, 1),
      );
      // Last month: 40 by the 30th.
      await seedPayment(app.db, 'l', amount: '40.00', paidAt: _at(2026, 10, 9));
      await app.pump(
        tester,
        const HomeScreen(),
        extra: [homePlanCardSlotProvider.overrideWithValue(null)],
      );
      await tester.pumpAndSettle();
      // With income the hero opens on what is left; a tap shows the spent.
      expect(_inHeader('Left to spend'), findsOneWidget);
      await tester.tap(find.byKey(const Key('home-hero')));
      await tester.pumpAndSettle();
      expect(_inHeader('Spent this month'), findsOneWidget);
      expect(_inHeader('RM 120.00'), findsOneWidget);
      expect(
        _inHeader('RM 80.00 more than this time last month'),
        findsOneWidget,
      );
      // Data from October reaches 3M, not a year back.
      expect(find.text('3M'), findsOneWidget);
      expect(find.text('1Y'), findsNothing);

      await tester.tap(find.text('1W'));
      await tester.pumpAndSettle();
      expect(_inHeader('Spent in the last 7 days'), findsOneWidget);
      expect(_inHeader('RM 20.00'), findsOneWidget);
    },
  );

  appTest('Left to spend keeps the Savings target and the choice is kept', (
    tester,
    app,
  ) async {
    await seedPayment(
      app.db,
      'r',
      amount: '1000.00',
      type: 'received',
      categoryId: 'income',
      paidAt: _at(2026, 11, 1),
    );
    await seedPayment(app.db, 'a', amount: '300.00', paidAt: _at(2026, 11, 3));
    await app.pump(
      tester,
      const HomeScreen(),
      extra: [homePlanCardSlotProvider.overrideWithValue(null)],
    );
    await tester.pumpAndSettle();
    // 1,000 × (50% + 30%) − 300; 30 Nov is the last day.
    expect(_inHeader('Left to spend'), findsOneWidget);
    expect(_inHeader('RM 500.00'), findsOneWidget);
    expect(_inHeader('of your RM 800.00 limit'), findsOneWidget);
    expect(find.text('Limit RM 800.00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-hero')));
    await tester.pumpAndSettle();
    expect(_inHeader('Spent this month'), findsOneWidget);
    expect(await app.prefs.getString('home.hero'), 'spent');
  });

  appTest(
    'the switch names both figures and picks one by tap',
    (tester, app) async {
      await seedPayment(
        app.db,
        'r',
        amount: '1000.00',
        type: 'received',
        categoryId: 'income',
        paidAt: _at(2026, 11, 1),
      );
      await seedPayment(
        app.db,
        'a',
        amount: '300.00',
        paidAt: _at(2026, 11, 3),
      );
      await app.pump(
        tester,
        const HomeScreen(),
        extra: [homePlanCardSlotProvider.overrideWithValue(null)],
      );
      await tester.pumpAndSettle();
      final sw = find.byKey(const Key('home-hero-switch'));
      expect(
        find.descendant(of: sw, matching: find.text('Left to spend')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: sw, matching: find.text('Spent this month')),
      );
      await tester.pumpAndSettle();
      expect(_inHeader('RM 300.00'), findsOneWidget);
      expect(await app.prefs.getString('home.hero'), 'spent');
    },
    // The test font is wide; on a phone both names fit at 393.
    size: const Size(900, 1000),
  );

  appTest('no income yet this month: based on last month\'s income', (
    tester,
    app,
  ) async {
    await seedPayment(
      app.db,
      'r',
      amount: '1000.00',
      type: 'received',
      categoryId: 'income',
      paidAt: _at(2026, 10, 25),
    );
    await seedPayment(app.db, 'a', amount: '900.00', paidAt: _at(2026, 11, 3));
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(_inHeader('Over this month\'s limit'), findsOneWidget);
    expect(_inHeader('RM 100.00'), findsOneWidget);
    expect(_inHeader('Based on October\'s income'), findsOneWidget);
  });

  appTest('no income at all: Spent only, with a link to add income', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'a', amount: '9.00', paidAt: _at(2026, 11, 3));
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(_inHeader('Spent this month'), findsOneWidget);
    expect(find.byKey(const Key('home-hero')), findsNothing);
    expect(find.text("Add income to see what's left"), findsOneWidget);
  });

  appTest('older payments add 3M, 1Y and All', (tester, app) async {
    await seedPayment(app.db, 'old', amount: '10.00', paidAt: _at(2025, 6, 1));
    await seedPayment(app.db, 'now', amount: '5.00', paidAt: _at(2026, 11, 2));
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    for (final p in ['1W', '1M', '3M', '1Y', 'All']) {
      expect(find.text(p), findsOneWidget);
    }
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(_inHeader('Spent since your first payment'), findsOneWidget);
    expect(_inHeader('RM 15.00'), findsOneWidget);
  });

  appTest('scrubbing the chart shows the running total of that day', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'a', amount: '100.00', paidAt: _at(2026, 11, 3));
    await seedPayment(app.db, 'b', amount: '20.00', paidAt: _at(2026, 11, 20));
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    final chart = find.byKey(const Key('home-chart'));
    // Day 10 of 30: after the first payment only.
    final box = tester.getRect(chart);
    final gesture = await tester.startGesture(
      Offset(box.left + box.width * 9 / 29, box.center.dy),
    );
    // A long press starts scrubbing.
    await tester.pump(const Duration(milliseconds: 600));
    expect(_inHeader('Spent by 10 Nov'), findsOneWidget);
    expect(_inHeader('RM 100.00'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_inHeader('RM 120.00'), findsOneWidget);
  });

  appTest('the round button hides and shows the chart', (tester, app) async {
    await seedPayment(app.db, 'a');
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-chart')), findsOneWidget);
    await tester.tap(find.byTooltip('Hide chart'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-chart')), findsNothing);
    await tester.tap(find.byTooltip('Show chart'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-chart')), findsOneWidget);
  });

  appTest(
    'last month\'s summary shows a teaser that opens nothing once closed',
    (tester, app) async {
      await seedPayment(app.db, 'a');
      final repo = FakeInsightsRepository(
        pages: [
          InsightPage([monthItem('2026-10', 'October 2026')], null),
        ],
      );
      final extra = [
        onlineFeaturesEnabledProvider.overrideWithValue(true),
        insightsRepositoryProvider.overrideWithValue(repo),
      ];
      await app.pump(tester, const HomeScreen(), extra: extra);
      await tester.pumpAndSettle();
      expect(find.text('Your October summary is ready'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('home-insight')));
      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-insight')), findsNothing);
      expect(await app.prefs.getString('home.insightDismissed'), '2026-10');
    },
  );

  appTest('an older summary shows no teaser', (tester, app) async {
    await seedPayment(app.db, 'a');
    final repo = FakeInsightsRepository(
      pages: [
        InsightPage([monthItem('2026-09', 'September 2026')], null),
      ],
    );
    await app.pump(
      tester,
      const HomeScreen(),
      extra: [
        onlineFeaturesEnabledProvider.overrideWithValue(true),
        insightsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-insight')), findsNothing);
  });
}
