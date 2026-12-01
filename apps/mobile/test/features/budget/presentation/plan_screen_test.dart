import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/budget/presentation/screens/plan_screen.dart';
import 'package:bolui/features/budget/presentation/widgets/home_plan_card.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';

int _nov(int day, [int hour = 12]) =>
    Myt.instant(2026, 11, day, hour).millisecondsSinceEpoch;

/// The worked example of BR-BUD-12 in November 2026.
Future<void> workedExample(TestApp app) async {
  await seedPayment(
    app.db,
    'inc',
    name: 'Boss',
    type: 'received',
    amount: '5000.00',
    categoryId: 'salary',
    paidAt: _nov(1),
  );
  await seedPayment(
    app.db,
    'rent',
    name: 'Landlord',
    amount: '1500.00',
    categoryId: 'housing',
    paidAt: _nov(2),
  );
  await seedPayment(
    app.db,
    'groc',
    name: 'Jaya Grocer',
    amount: '800.00',
    categoryId: 'groceries',
    paidAt: _nov(3),
  );
  await seedPayment(
    app.db,
    'food',
    name: 'Kopi',
    amount: '1700.00',
    categoryId: 'food',
    paidAt: _nov(4),
  );
  await seedPayment(
    app.db,
    'asb',
    name: 'ASB',
    amount: '500.00',
    categoryId: 'savings',
    paidAt: _nov(5),
  );
}

void main() {
  appTest(
    'Plan shows the worked example BR-BUD-12 with status words and pace',
    (tester, app) async {
      await workedExample(app);
      await app.pump(tester, const PlanScreen());
      await tester.pumpAndSettle();
      expect(find.text('November 2026 so far'), findsOneWidget);
      expect(find.byKey(const Key('plan-income')), findsOneWidget);
      expect(find.text('RM 5,000.00'), findsOneWidget);
      expect(find.text('RM 2,300.00'), findsOneWidget);
      expect(find.text('of RM 2,500.00 target'), findsOneWidget);
      expect(find.text('92%'), findsOneWidget);
      expect(find.text('close to limit'), findsOneWidget);
      expect(find.text('RM 1,700.00'), findsOneWidget);
      expect(find.text('113%'), findsOneWidget);
      expect(find.text('over by RM 200.00'), findsOneWidget);
      expect(find.text('RM 1,000.00'), findsOneWidget);
      expect(find.text('on track'), findsOneWidget);
      expect(find.text('of which RM 500.00 moved to savings'), findsOneWidget);
      expect(find.text('RM 4,000.00'), findsOneWidget);
      // 30 Nov: 4,000 ÷ 30 × 30.
      expect(
        find.text('At this pace: RM 4,000.00 by month end'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('plan-uncategorized')), findsNothing);
    },
  );

  appTest(
    'TC-BUD-02 income RM 0: amounts, "–" and "No income recorded this month."',
    (tester, app) async {
      await seedPayment(
        app.db,
        'a',
        name: 'Kopi',
        amount: '12.00',
        categoryId: 'food',
        paidAt: _nov(10),
      );
      await app.pump(tester, const PlanScreen());
      await tester.pumpAndSettle();
      expect(find.text('No income recorded this month.'), findsOneWidget);
      expect(find.text('–'), findsNWidgets(3));
      expect(find.text('RM 12.00'), findsWidgets);
      expect(find.text('on track'), findsNothing);
      expect(find.textContaining('over by'), findsNothing);
      expect(find.text('Over by RM 12.00'), findsOneWidget);
    },
  );

  appTest('the month switcher shows past months without "so far" and no pace', (
    tester,
    app,
  ) async {
    await workedExample(app);
    await app.pump(tester, const PlanScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-month-prev')));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('No income recorded this month.'), findsOneWidget);
    expect(find.byKey(const Key('plan-pace')), findsNothing);
    await tester.tap(find.byKey(const Key('plan-month-next')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026 so far'), findsOneWidget);
    final next = tester.widget<IconButton>(
      find.byKey(const Key('plan-month-next')),
    );
    expect(next.onPressed, isNull);
  });

  appTest(
    'TC-BUD-07 targets 50/30/30: Save disabled with the message; 60/20/20 saves',
    (tester, app) async {
      await app.pump(tester, const PlanScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-edit-targets')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('targets-error')), findsNothing);
      await tester.enterText(find.byKey(const Key('target-savings')), '30');
      await tester.pump();
      expect(find.text('The three parts must add up to 100%.'), findsOneWidget);
      expect(find.text('Total 110%'), findsOneWidget);
      final save = tester.widget<FilledButton>(
        find.byKey(const Key('targets-save')),
      );
      expect(save.onPressed, isNull);

      await tester.enterText(find.byKey(const Key('target-needs')), '60');
      await tester.enterText(find.byKey(const Key('target-wants')), '20');
      await tester.enterText(find.byKey(const Key('target-savings')), '20');
      await tester.pump();
      expect(find.byKey(const Key('targets-error')), findsNothing);
      await tester.tap(find.byKey(const Key('targets-save')));
      await tester.pumpAndSettle();
      expect(find.text('Target 60%'), findsOneWidget);
      final outbox = await app.db.select(app.db.syncOutbox).getSingle();
      expect(jsonDecode(outbox.payloadJson)['data'], {
        'needsPct': 60,
        'wantsPct': 20,
        'savingsPct': 20,
      });
    },
  );

  appTest(
    'BR-BUD-03 / BR-BUD-10 Categorise opens Activity with only the uncategorized payments',
    (tester, app) async {
      await app.prefs.setBool(OnboardingKeys.done, true);
      await app.prefs.setBool(PaymentApps.chosenKey, true);
      await seedPayment(
        app.db,
        'u',
        name: 'Mystery Shop',
        amount: '45.00',
        categoryId: null,
        paidAt: _nov(20),
      );
      await seedPayment(
        app.db,
        'r',
        name: 'Pak Ali',
        type: 'received',
        amount: '50.00',
        categoryId: null,
        paidAt: _nov(21),
      );
      await seedPayment(
        app.db,
        'k',
        name: 'Kopi',
        amount: '9.00',
        categoryId: 'food',
        paidAt: _nov(22),
      );
      await app.pumpRouter(tester, location: '/plan');
      await tester.pumpAndSettle();
      expect(
        find.text('Categorise 1 payment to see your full income'),
        findsOneWidget,
      );
      expect(find.text('1 uncategorized payment · RM 45.00'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('plan-uncategorized')),
          matching: find.text('Categorise'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mystery Shop'), findsOneWidget);
      expect(find.text('Pak Ali'), findsOneWidget);
      expect(find.text('Kopi'), findsNothing);
    },
  );

  appTest(
    'Home: this month\'s 50/30/20 card shows three bars with status words',
    (tester, app) async {
      await workedExample(app);
      await app.pump(tester, const Scaffold(body: HomePlanCard()));
      await tester.pumpAndSettle();
      expect(find.text("This month's 50/30/20"), findsOneWidget);
      expect(find.byKey(const Key('home-bar-needs')), findsOneWidget);
      expect(find.byKey(const Key('home-bar-wants')), findsOneWidget);
      expect(find.byKey(const Key('home-bar-savings')), findsOneWidget);
      expect(find.text('92% · close to limit'), findsOneWidget);
      expect(find.text('113% · over by RM 200.00'), findsOneWidget);
      expect(find.text('100% · on track'), findsOneWidget);
    },
  );

  appTest('Home card opens Plan', (tester, app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-plan-card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plan-edit-targets')), findsOneWidget);
  });
}
