import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/categories/presentation/screens/categories_screen.dart';

import '../../../support/harness.dart';

void main() {
  appTest(
    'lists the Spent categories with buckets and the Received ones with Counts as income',
    (tester, app) async {
      await app.pump(tester, const CategoriesScreen());
      await tester.pumpAndSettle();
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('category-food')),
          matching: find.text('Wants'),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('income-refund')));
      await tester.pumpAndSettle();
      expect(find.text('Income'), findsOneWidget);
      final refund = tester.widget<Switch>(
        find.byKey(const Key('income-refund')),
      );
      expect(refund.value, isFalse);
      // BR-CAT-03: switch Refund on.
      await tester.tap(find.byKey(const Key('income-refund')));
      await tester.pumpAndSettle();
      final row = await app.db.categoryById('refund').getSingle();
      expect(row.countsAsIncome, isTrue);
      expect(row.syncState, 'dirty');
    },
  );

  appTest('BR-CAT-02 move Food to Needs from the bucket menu', (
    tester,
    app,
  ) async {
    await app.pump(tester, const CategoriesScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bucket-menu-food')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bucket-option-needs')).last);
    await tester.pumpAndSettle();
    expect((await app.db.categoryById('food').getSingle()).bucket, 'needs');
    expect(
      find.descendant(
        of: find.byKey(const Key('category-food')),
        matching: find.text('Needs'),
      ),
      findsOneWidget,
    );
    final outbox = await app.db.select(app.db.syncOutbox).get();
    expect(outbox.single.entityId, 'food');
  });

  appTest(
    'BR-CAT-04 add a category that works like Food; a taken name shows the error',
    (tester, app) async {
      await app.pump(tester, const CategoriesScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-add')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('category-name')),
        'groceries',
      );
      await tester.tap(find.byKey(const Key('category-save')));
      await tester.pump();
      expect(
        find.text('You already have a category with this name.'),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('category-name')), 'Mamak');
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('category-bucket')),
          matching: find.text('Needs'),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('category-works-like')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-save')));
      await tester.pumpAndSettle();

      expect(find.text('Mamak added'), findsOneWidget);
      expect(find.text('Mamak'), findsOneWidget);
      expect(find.text('Works like Food'), findsOneWidget);
      final rows = await (app.db.select(
        app.db.categories,
      )..where((t) => t.name.equals('Mamak'))).get();
      expect(rows.single.canonicalId, 'food');
      expect(rows.single.bucket, 'needs');
      expect(rows.single.isDefault, isFalse);
    },
  );

  appTest(
    'BR-CAT-05 rename a default; archive a custom one; defaults have no Archive',
    (tester, app) async {
      await app.pump(tester, const CategoriesScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-archive')), findsNothing);
      expect(
        find.text('Default category: it can be renamed, not deleted.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('category-name')), 'Makan');
      await tester.tap(find.byKey(const Key('category-save')));
      await tester.pumpAndSettle();
      expect(find.text('Makan'), findsOneWidget);
      expect((await app.db.categoryById('food').getSingle()).name, 'Makan');

      // A custom one can be archived, then restored.
      await tester.tap(find.byKey(const Key('category-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('category-name')), 'Hobby');
      await tester.tap(find.byKey(const Key('category-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hobby'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-archive')));
      await tester.pumpAndSettle();
      expect(find.text('Hobby archived'), findsOneWidget);
      expect(find.text('Archived'), findsOneWidget);
      final hobby = await (app.db.select(
        app.db.categories,
      )..where((t) => t.name.equals('Hobby'))).getSingle();
      expect(hobby.archived, isTrue);
      await tester.tap(find.byKey(Key('restore-${hobby.id}')));
      await tester.pumpAndSettle();
      expect(
        (await app.db.categoryById(hobby.id).getSingle()).archived,
        isFalse,
      );
    },
    size: const Size(411, 2000),
  );
}
