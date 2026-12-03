import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/core/widgets/ui/ui.dart';
import 'package:bolui/features/budget/domain/entities/plan_targets.dart';
import 'package:bolui/features/budget/presentation/providers/plan_providers.dart';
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
    categoryId: 'income',
    paidAt: _nov(1),
  );
  await seedPayment(
    app.db,
    'rent',
    name: 'Landlord',
    amount: '1500.00',
    categoryId: 'bills',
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
      expect(find.text('1 Nov – Now'), findsOneWidget);
      Finder inside(String key, String text) =>
          find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
      // The hero: what is left of the income, a tap for what was spent.
      expect(inside('plan-left', 'Left of your income'), findsOneWidget);
      expect(inside('plan-left', 'RM 1,000.00'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('plan-income'))).data,
        'RM 5,000.00',
      );
      expect(inside('tile-needs', 'RM 2,300.00'), findsOneWidget);
      expect(inside('tile-needs', 'of RM 2,500.00 target'), findsOneWidget);
      expect(inside('tile-needs', 'RM 200.00 left'), findsOneWidget);
      expect(inside('tile-needs', 'Close to limit'), findsOneWidget);
      expect(inside('tile-wants', 'RM 1,700.00'), findsOneWidget);
      expect(inside('tile-wants', '113%'), findsOneWidget);
      expect(inside('tile-wants', 'Over by RM 200.00'), findsOneWidget);
      expect(inside('tile-savings', 'RM 1,000.00'), findsOneWidget);
      expect(inside('tile-savings', 'On track'), findsOneWidget);
      expect(find.text('of which RM 500.00 moved to savings'), findsOneWidget);
      // 30 Nov: 4,000 ÷ 30 × 30.
      expect(
        find.text('At this pace: RM 4,000.00 by month end'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('plan-hero')));
      await tester.pumpAndSettle();
      expect(inside('plan-spent', 'Spent this month'), findsOneWidget);
      expect(inside('plan-spent', 'RM 4,000.00'), findsOneWidget);
      expect(find.byKey(const Key('plan-uncategorized')), findsNothing);
    },
  );

  appTest('a tiny income: no absurd percentages, one Savings message', (
    tester,
    app,
  ) async {
    await seedPayment(
      app.db,
      'inc',
      name: 'LIM JIA WEI',
      type: 'received',
      amount: '45.00',
      categoryId: 'income',
      paidAt: _nov(1),
    );
    await seedPayment(
      app.db,
      'rent',
      name: 'Landlord',
      amount: '1200.00',
      categoryId: 'bills',
      paidAt: _nov(2),
    );
    await app.pump(tester, const PlanScreen());
    await tester.pumpAndSettle();
    // Needs: 1,200 of a RM 22.50 target, more than the whole income.
    expect(find.text('More than your income'), findsOneWidget);
    expect(find.textContaining('5333%'), findsNothing);
    // Savings: the amount and the pill say the same thing.
    expect(find.text('Over by RM 1,155.00'), findsNWidgets(2));
    expect(find.textContaining('hort by'), findsNothing);
  });

  appTest(
    'TC-BUD-02 income RM 0: amounts only and "No income recorded this month."',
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
      expect(
        find.text('Add your income to see your 50/30/20 plan.'),
        findsOneWidget,
      );
      // A calm state before payday: amounts only, no bars, status or "Over".
      expect(find.byKey(const Key('plan-spent')), findsOneWidget);
      expect(find.text('RM 12.00'), findsWidgets);
      expect(find.text('–'), findsNothing);
      for (final b in ['needs', 'wants', 'savings']) {
        expect(
          find.descendant(
            of: find.byKey(Key('tile-$b')),
            matching: find.byType(MeterBar),
          ),
          findsNothing,
        );
      }
      expect(find.text('On track'), findsNothing);
      expect(find.textContaining('ver by'), findsNothing);
    },
  );

  appTest(
    'the month switcher shows past months by name and the current one up to now, with no pace for past months',
    (tester, app) async {
      await workedExample(app);
      await app.pump(tester, const PlanScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-month-prev')));
      await tester.pumpAndSettle();
      expect(find.text('October'), findsOneWidget);
      // Nothing in October: the illustrated empty state says so.
      expect(find.byKey(const Key('plan-empty')), findsOneWidget);
      expect(find.text('No income recorded this month.'), findsOneWidget);
      expect(find.byKey(const Key('plan-pace')), findsNothing);
      await tester.tap(find.byKey(const Key('plan-month-next')));
      await tester.pumpAndSettle();
      expect(find.text('1 Nov – Now'), findsOneWidget);
      final next = tester.widget<CircleIconButton>(
        find.byKey(const Key('plan-month-next')),
      );
      expect(next.onPressed, isNull);
    },
  );

  appTest(
    'TC-BUD-07 targets 50/30/30: Save disabled with the message; 60/20/20 saves',
    (tester, app) async {
      await seedPayment(app.db, 'k', amount: '9.00', paidAt: _nov(3));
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
        find.descendant(
          of: find.byKey(const Key('targets-save')),
          matching: find.byType(FilledButton),
        ),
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
      expect(find.text('1 uncategorised payment'), findsOneWidget);
      expect(find.text('RM 45.00'), findsWidgets);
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
      // The status in its colour, the share of the target beside it.
      expect(find.text('Close to limit'), findsOneWidget);
      expect(find.text('92%'), findsOneWidget);
      expect(find.text('Over by RM 200.00'), findsOneWidget);
      expect(find.text('113%'), findsOneWidget);
      expect(find.text('On track'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.textContaining('·'), findsNothing);
    },
  );

  appTest('Home card opens Plan', (tester, app) async {
    await seedPayment(app.db, 'p1');
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-plan-card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plan-edit-targets')), findsOneWidget);
  });

  appTest('Categories: ranked bars under their bucket, with the change '
      'against last month by this day', (tester, app) async {
    await workedExample(app);
    // October to the 30th: Bills 1,000 (Nov +50%); after the 30th: not
    // counted.
    await seedPayment(
      app.db,
      'oct-rent',
      amount: '1000.00',
      categoryId: 'bills',
      paidAt: Myt.instant(2026, 10, 2, 12).millisecondsSinceEpoch,
    );
    await seedPayment(
      app.db,
      'oct-late',
      amount: '900.00',
      categoryId: 'bills',
      paidAt: Myt.instant(2026, 10, 31, 12).millisecondsSinceEpoch,
    );
    await app.pump(tester, const PlanScreen());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('plan-category-food')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
    // Needs, largest first, then Wants.
    expect(
      top('plan-category-section-needs'),
      lessThan(top('plan-category-bills')),
    );
    expect(
      top('plan-category-bills'),
      lessThan(top('plan-category-groceries')),
    );
    expect(
      top('plan-category-groceries'),
      lessThan(top('plan-category-section-wants')),
    );
    expect(
      top('plan-category-section-wants'),
      lessThan(top('plan-category-food')),
    );
    expect(find.text('Change against October by this day'), findsOneWidget);
    final change = tester.widget<ChangeLabel>(
      find.descendant(
        of: find.byKey(const Key('plan-category-bills')),
        matching: find.byType(ChangeLabel),
      ),
    );
    expect((change.percent, change.up), (50, true));
    // Nothing in October to compare Groceries with.
    expect(
      find.descendant(
        of: find.byKey(const Key('plan-category-groceries')),
        matching: find.byType(ChangeLabel),
      ),
      findsNothing,
    );
  });

  appTest('Edit targets: a slider sets the number field', (tester, app) async {
    await app.pump(tester, const PlanScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-edit-targets')));
    await tester.pumpAndSettle();
    final slider = find.byKey(const Key('target-slider-needs'));
    final r = tester.getRect(slider);
    await tester.tapAt(Offset(r.left + r.width * 0.6, r.center.dy));
    await tester.pump();
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('target-needs')),
        matching: find.byType(EditableText),
      ),
    );
    final v = int.parse(field.controller.text);
    expect(v, greaterThan(50));
    expect(find.text('Total ${v + 50}%'), findsOneWidget);
    expect(find.byKey(const Key('targets-error')), findsOneWidget);
  });

  appTest('Home card before payday: amounts only, no "Over"', (
    tester,
    app,
  ) async {
    await seedPayment(
      app.db,
      'a',
      name: 'Kopi',
      amount: '12.00',
      categoryId: 'food',
      paidAt: _nov(10),
    );
    await app.pump(tester, const Scaffold(body: HomePlanCard()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-plan-no-income')), findsOneWidget);
    expect(find.byType(MeterBar), findsNothing);
    expect(find.textContaining('ver by'), findsNothing);
    expect(find.text('–'), findsNothing);
  });

  appTest('Home measures the month against last month\'s income until this '
      'month\'s passes it', (tester, app) async {
    await seedPayment(
      app.db,
      'oct-salary',
      name: 'Boss',
      type: 'received',
      amount: '5000.00',
      categoryId: 'income',
      paidAt: Myt.instant(2026, 10, 25, 12).millisecondsSinceEpoch,
    );
    await seedPayment(
      app.db,
      'gift',
      name: 'Lim',
      type: 'received',
      amount: '45.00',
      categoryId: 'income',
      paidAt: _nov(1),
    );
    await seedPayment(
      app.db,
      'rent',
      name: 'Landlord',
      amount: '1500.00',
      categoryId: 'bills',
      paidAt: _nov(2),
    );
    await seedPayment(
      app.db,
      'food',
      name: 'Kopi',
      amount: '1700.00',
      categoryId: 'food',
      paidAt: _nov(4),
    );
    await app.pump(tester, const Scaffold(body: HomePlanCard()));
    await tester.pumpAndSettle();
    expect(find.text("Based on October's income"), findsOneWidget);
    // Targets of RM 5,000: Needs 2,500, Wants 1,500.
    expect(find.text('On track'), findsWidgets);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Over by RM 200.00'), findsOneWidget);
    expect(find.text('113%'), findsOneWidget);
    expect(find.textContaining('More than your income'), findsNothing);
  });

  group('a bucket with a 0% target', () {
    const noWants = PlanTargets(needsPct: 80, wantsPct: 0, savingsPct: 20);
    final targets = planTargetsProvider.overrideWith(
      (ref) => Stream.value(noWants),
    );

    Future<void> income(TestApp app) => seedPayment(
      app.db,
      'inc',
      name: 'Boss',
      type: 'received',
      amount: '5000.00',
      categoryId: 'income',
      paidAt: _nov(1),
    );

    appTest('is left out while nothing goes in it', (tester, app) async {
      await income(app);
      await seedPayment(app.db, 'rent', amount: '1500.00', categoryId: 'bills');
      await app.pump(
        tester,
        const Scaffold(body: HomePlanCard()),
        extra: [targets],
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-bar-needs')), findsOneWidget);
      expect(find.byKey(const Key('home-bar-wants')), findsNothing);
    });

    appTest('shows once something is spent in it', (tester, app) async {
      await income(app);
      await seedPayment(app.db, 'kopi', amount: '12.00', categoryId: 'food');
      await app.pump(
        tester,
        const Scaffold(body: HomePlanCard()),
        extra: [targets],
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-bar-wants')), findsOneWidget);
    });
  });
}
