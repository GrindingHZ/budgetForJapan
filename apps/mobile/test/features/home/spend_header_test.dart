import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/di/slots.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/core/widgets/ui/ui.dart';
import 'package:bolui/features/home/presentation/providers/home_providers.dart';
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
      // This month's running total against last month's; no periods, no
      // legend, no limit line.
      final chart = tester.widget<LineChart>(find.byType(LineChart));
      expect(chart.compare, isNotNull);
      expect(chart.reference, isNull);
      for (final gone in ['1W', '1M', '3M', '1Y', 'All']) {
        expect(find.text(gone), findsNothing);
      }
      expect(find.textContaining('3 months'), findsNothing);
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
    // The chart for Left: one bar of spent against the limit, today marked.
    Finder bar(String text) => find.descendant(
      of: find.byKey(const Key('home-allowance')),
      matching: find.text(text),
    );
    expect(bar('RM 300.00 spent'), findsOneWidget);
    expect(bar('RM 800.00 limit'), findsOneWidget);
    expect(bar('Today'), findsOneWidget);
    expect(find.byKey(const Key('home-chart')), findsNothing);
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

  appTest('nothing spent yet this month: the chart says so', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'old', amount: '10.00', paidAt: _at(2026, 10, 3));
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(_inHeader('RM 0.00'), findsOneWidget);
    expect(find.text('Nothing spent this month yet'), findsOneWidget);
    expect(find.byKey(const Key('home-chart')), findsNothing);
  });

  appTest('over the limit: the amount and the bar turn red', (
    tester,
    app,
  ) async {
    await seedPayment(
      app.db,
      'r',
      amount: '100.00',
      type: 'received',
      categoryId: 'income',
      paidAt: _at(2026, 11, 1),
    );
    await seedPayment(app.db, 'a', amount: '90.00', paidAt: _at(2026, 11, 3));
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(_inHeader("Over this month's limit"), findsOneWidget);
    expect(_inHeader('RM 10.00'), findsOneWidget);
    final bar = tester.widget<MeterBar>(
      find.descendant(
        of: find.byKey(const Key('home-allowance')),
        matching: find.byType(MeterBar),
      ),
    );
    expect(bar.value, greaterThan(bar.max));
    expect(bar.semanticLabel, 'RM 90.00 spent of your RM 80.00 limit');
  });

  group('the switch hint', () {
    Future<void> income(TestApp app) async {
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
    }

    Future<void> visit(WidgetTester tester, TestApp app) async {
      await tester.pumpWidget(const SizedBox());
      await app.pump(
        tester,
        const HomeScreen(),
        extra: [homePlanCardSlotProvider.overrideWithValue(null)],
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Past its short delay, mid-animation.
      await tester.pump(const Duration(milliseconds: 800));
    }

    final hand = find.byKey(const Key('tap-hint'));

    appTest(
      'plays on a first visit and is gone for good after a chip tap',
      (tester, app) async {
        await income(app);
        await visit(tester, app);
        expect(hand, findsOneWidget);
        expect(await app.prefs.getInt(HomeSwitchHintController.shownKey), 1);
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('home-hero-switch')),
            matching: find.text('Spent this month'),
          ),
        );
        await tester.pump();
        expect(hand, findsNothing);
        await tester.pumpAndSettle();
        expect(
          await app.prefs.getInt(HomeSwitchHintController.tappedKey),
          app.clock.nowMs(),
        );
        await visit(tester, app);
        expect(hand, findsNothing);
        await tester.pumpAndSettle();
      },
      size: const Size(900, 1000),
    );

    appTest('plays out by itself and stops after three visits', (
      tester,
      app,
    ) async {
      await income(app);
      for (var i = 0; i < 3; i++) {
        await visit(tester, app);
        expect(hand, findsOneWidget);
        await tester.pumpAndSettle();
        expect(hand, findsNothing);
      }
      await visit(tester, app);
      expect(hand, findsNothing);
      await tester.pumpAndSettle();
    });

    appTest('plays once more after 14 days without a tap', (tester, app) async {
      await income(app);
      final now = app.clock.nowMs();
      await app.prefs.setInt(
        HomeSwitchHintController.tappedKey,
        now - const Duration(days: 15).inMilliseconds,
      );
      await visit(tester, app);
      expect(hand, findsOneWidget);
      await tester.pumpAndSettle();
      expect(await app.prefs.getInt(HomeSwitchHintController.nudgedKey), now);
      await visit(tester, app);
      expect(hand, findsNothing);
      await tester.pumpAndSettle();
    });

    appTest('holds still with reduced motion', (tester, app) async {
      await income(app);
      await app.pump(
        tester,
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: HomeScreen(),
        ),
        extra: [homePlanCardSlotProvider.overrideWithValue(null)],
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Across what would be the presses: no scale, no ripple.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        expect(hand, findsOneWidget);
        for (final t in tester.widgetList<Transform>(
          find.descendant(of: hand, matching: find.byType(Transform)),
        )) {
          expect(t.transform.getMaxScaleOnAxis(), 1.0);
        }
      }
      await tester.pumpAndSettle();
    });

    test('rule: three shows until a tap, then one after a 14-day gap', () {
      const day = 24 * 60 * 60 * 1000;
      bool shows(int shown, int? tapped, int? nudged, int now) =>
          SwitchHintRule.shows(
            shown: shown,
            tappedAt: tapped,
            nudgedAt: nudged,
            now: now,
          );
      expect(shows(0, null, null, 0), isTrue);
      expect(shows(2, null, null, 0), isTrue);
      expect(shows(3, null, null, 0), isFalse);
      expect(shows(1, 0, null, 13 * day), isFalse);
      expect(shows(1, 0, null, 14 * day), isTrue);
      expect(shows(1, 0, 14 * day, 40 * day), isFalse);
    });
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
