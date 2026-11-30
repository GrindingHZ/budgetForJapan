import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';
import 'package:bolui/features/insights/presentation/providers/insights_providers.dart';
import 'package:bolui/features/insights/presentation/screens/insight_month_screen.dart';
import 'package:bolui/features/insights/presentation/screens/insights_screen.dart';

import '../../support/harness.dart';
import 'insights_fakes.dart';

void main() {
  late FakeInsightsRepository repo;

  setUp(() => repo = FakeInsightsRepository(months: {'2026-10': insight()}));

  List<Override> overrides({
    bool online = true,
    Future<GenerateResult> Function(String)? generator,
  }) => [
    onlineFeaturesEnabledProvider.overrideWithValue(online),
    insightsRepositoryProvider.overrideWithValue(repo),
    devInsightGeneratorProvider.overrideWithValue(generator),
  ];

  group('one month (BR-INS-05/06)', () {
    appTest(
      'BR-INS-05 the AI summary comes first with its label, then every fact as its own row',
      (tester, app) async {
        await app.pump(
          tester,
          const InsightMonthScreen(month: '2026-10'),
          extra: overrides(),
        );
        await tester.pumpAndSettle();
        expect(find.text('October 2026'), findsOneWidget);
        expect(
          find.text('Summary written by AI from the facts below.'),
          findsOneWidget,
        );
        expect(find.textContaining('mostly from ZUS Coffee'), findsOneWidget);
        for (final f in [factF01, factF03, factF05]) {
          expect(find.byKey(Key('insight-fact-${f.id}')), findsOneWidget);
          expect(find.text(f.text), findsOneWidget);
        }
        // The summary is above the facts.
        final summaryY = tester
            .getTopLeft(find.byKey(const Key('insight-summary')))
            .dy;
        final factY = tester
            .getTopLeft(find.byKey(const Key('insight-fact-F01')))
            .dy;
        expect(summaryY, lessThan(factY));
        expect(find.byKey(const Key('insight-changed')), findsNothing);
      },
    );

    appTest('BR-INS-04 a template summary says it is built from the facts', (
      tester,
      app,
    ) async {
      repo.months['2026-10'] = insight(source: SummarySource.template);
      await app.pump(
        tester,
        const InsightMonthScreen(month: '2026-10'),
        extra: overrides(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Summary built from the facts below.'), findsOneWidget);
      expect(
        find.text('Summary written by AI from the facts below.'),
        findsNothing,
      );
    });

    appTest(
      'TC-INS-07 BR-INS-06 changed payments: live facts and "Written before later changes"',
      (tester, app) async {
        repo.months['2026-10'] = insight(
          changed: true,
          facts: const [
            factF01,
            InsightFact(
              id: 'F03',
              priority: 2,
              text:
                  'Food & Dining is up: RM 850.00 against RM 590.10 (44% more)',
            ),
          ],
        );
        await app.pump(
          tester,
          const InsightMonthScreen(month: '2026-10'),
          extra: overrides(),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('insight-changed')), findsOneWidget);
        expect(find.text('Written before later changes'), findsOneWidget);
        expect(
          find.text(
            'Food & Dining is up: RM 850.00 against RM 590.10 (44% more)',
          ),
          findsOneWidget,
        );
        // The stored summary stays as written.
        expect(find.textContaining('RM 812.40'), findsOneWidget);
      },
    );

    appTest('a month without an insight says so', (tester, app) async {
      await app.pump(
        tester,
        const InsightMonthScreen(month: '2026-09'),
        extra: overrides(),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insight-not-found')), findsOneWidget);
    });

    appTest('no facts shows a line instead of an empty card', (
      tester,
      app,
    ) async {
      repo.months['2026-10'] = insight(facts: const []);
      await app.pump(
        tester,
        const InsightMonthScreen(month: '2026-10'),
        extra: overrides(),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insight-no-facts')), findsOneWidget);
    });

    appTest('the facts are read again on each open (live, TC-INS-07)', (
      tester,
      app,
    ) async {
      await app.pump(
        tester,
        const InsightMonthScreen(month: '2026-10'),
        extra: overrides(),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await app.pump(
        tester,
        const InsightMonthScreen(month: '2026-10'),
        extra: overrides(),
      );
      await tester.pumpAndSettle();
      expect(repo.monthCalls, ['2026-10', '2026-10']);
    });
  });

  group('the list', () {
    appTest('empty state', (tester, app) async {
      await app.pump(tester, const InsightsScreen(), extra: overrides());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insights-empty')), findsOneWidget);
    });

    appTest('signed out asks to sign in and sends nothing', (
      tester,
      app,
    ) async {
      await app.pump(
        tester,
        const InsightsScreen(),
        extra: overrides(online: false),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insights-signed-out')), findsOneWidget);
      expect(repo.listCalls, isEmpty);
    });

    appTest('months newest first with their source; older months on demand', (
      tester,
      app,
    ) async {
      repo.pages = [
        InsightPage([
          monthItem('2026-10', 'October 2026'),
          monthItem(
            '2026-09',
            'September 2026',
            source: SummarySource.template,
          ),
        ], 'c1'),
        InsightPage([monthItem('2026-08', 'August 2026')], null),
      ];
      await app.pump(tester, const InsightsScreen(), extra: overrides());
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('September 2026'), findsOneWidget);
      expect(find.textContaining('Written by AI'), findsOneWidget);
      expect(find.textContaining('From the facts'), findsOneWidget);
      expect(find.text('August 2026'), findsNothing);
      await tester.tap(find.byKey(const Key('insights-more')));
      await tester.pumpAndSettle();
      expect(find.text('August 2026'), findsOneWidget);
      expect(find.byKey(const Key('insights-more')), findsNothing);
      expect(repo.listCalls, [null, 'c1']);
    });

    appTest('release builds have no Generate now', (tester, app) async {
      await app.pump(tester, const InsightsScreen(), extra: overrides());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insights-generate')), findsNothing);
    });

    appTest('E2E-10 dev builds: Generate now builds last month and reloads', (
      tester,
      app,
    ) async {
      final asked = <String>[];
      await app.pump(
        tester,
        const InsightsScreen(),
        extra: overrides(
          generator: (m) async {
            asked.add(m);
            repo.pages = [
              InsightPage([monthItem('2026-10', 'October 2026')], null),
            ];
            return GenerateResult(month: m, written: 1, ai: 1, template: 0);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insights-empty')), findsOneWidget);
      await tester.tap(find.byKey(const Key('insights-generate')));
      await tester.pumpAndSettle();
      // 30 Nov 2026 (the test clock) → October.
      expect(asked, ['2026-10']);
      expect(find.text('October 2026'), findsOneWidget);
      expect(
        find.text('2026-10: 1 written, 1 by AI, 0 from the template.'),
        findsOneWidget,
      );
    });
  });
}
