import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/categories/domain/entities/category.dart';
import 'package:bolui/features/categories/domain/rules/category_rules.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

import '../../../support/categories.dart';

void main() {
  final all = defaultCategoryEntities();
  Category byId(String id) => all.firstWhere((c) => c.id == id);

  group('BR-CAT-04 name', () {
    CategoryNameError? check(
      String name, {
      PaymentType type = PaymentType.spent,
      String? exclude,
    }) => CategoryRules.validateName(
      name,
      type: type,
      existing: all,
      excludeId: exclude,
    );

    test('1–30 characters after trimming', () {
      expect(check(''), CategoryNameError.empty);
      expect(check('   '), CategoryNameError.empty);
      expect(check('A'), isNull);
      expect(check('x' * 30), isNull);
      expect(check('x' * 31), CategoryNameError.tooLong);
      expect(check('  ${'x' * 30}  '), isNull);
    });

    test('unique per type, ignoring case', () {
      expect(check('groceries'), CategoryNameError.taken);
      expect(check('  GROCERIES '), CategoryNameError.taken);
      // A Received category may share a Spent name (BR-CAT-01: one type each).
      expect(check('Groceries', type: PaymentType.received), isNull);
      expect(
        check('salary', type: PaymentType.received),
        CategoryNameError.taken,
      );
    });

    test('renaming keeps its own name free', () {
      expect(check('food & dining', exclude: 'food'), isNull);
      expect(check('Groceries', exclude: 'food'), CategoryNameError.taken);
    });

    test('an archived name is still taken', () {
      final withArchived = [
        ...all,
        customCategory('m', 'Mamak', archived: true),
      ];
      expect(
        CategoryRules.validateName(
          'mamak',
          type: PaymentType.spent,
          existing: withArchived,
        ),
        CategoryNameError.taken,
      );
    });

    test('cleanName trims and collapses spaces', () {
      expect(CategoryRules.cleanName('  Kopi   & Teh '), 'Kopi & Teh');
    });
  });

  test(
    'BR-CAT-02 / BR-CAT-03 a Spent category has one bucket; a Received one counts as income or not',
    () {
      expect(CategoryRules.bucketFor(PaymentType.spent, null), Bucket.wants);
      expect(
        CategoryRules.bucketFor(PaymentType.spent, Bucket.needs),
        Bucket.needs,
      );
      expect(
        CategoryRules.bucketFor(PaymentType.received, Bucket.needs),
        isNull,
      );
      expect(
        CategoryRules.countsAsIncomeFor(PaymentType.received, true),
        isTrue,
      );
      expect(CategoryRules.countsAsIncomeFor(PaymentType.spent, true), isFalse);
      expect(CategoryRules.canMoveBucket(byId('food')), isTrue);
      expect(CategoryRules.canMoveBucket(byId('salary')), isFalse);
      expect(CategoryRules.canToggleIncome(byId('refund')), isTrue);
      expect(CategoryRules.canToggleIncome(byId('food')), isFalse);
    },
  );

  test('BR-CAT-03 Refund and Repayment start off', () {
    expect(byId('refund').countsAsIncome, isFalse);
    expect(byId('repayment').countsAsIncome, isFalse);
    expect(byId('salary').countsAsIncome, isTrue);
  });

  test(
    'BR-CAT-05 any category can be renamed; only custom ones archived; defaults never',
    () {
      expect(CategoryRules.canRename(byId('food')), isTrue);
      expect(CategoryRules.canArchive(byId('food')), isFalse);
      final custom = customCategory('c', 'Mamak');
      expect(CategoryRules.canArchive(custom), isTrue);
      final archived = customCategory('c', 'Mamak', archived: true);
      expect(CategoryRules.canArchive(archived), isFalse);
      expect(CategoryRules.canRestore(archived), isTrue);
      expect(CategoryRules.isPickable(archived, PaymentType.spent), isFalse);
      expect(
        CategoryRules.isPickable(byId('food'), PaymentType.received),
        isFalse,
      );
    },
  );

  test('BR-CAT-04 Works like… offers the defaults of the same type only', () {
    final spent = CategoryRules.worksLikeOptions(PaymentType.spent, [
      ...all,
      customCategory('c', 'Mamak', canonicalId: 'food'),
    ]);
    expect(spent.map((c) => c.id), [
      'food',
      'groceries',
      'transport',
      'bills',
      'housing',
      'health',
      'shopping',
      'entertainment',
      'transfer_out',
      'savings',
      'other',
    ]);
    expect(
      CategoryRules.isDefaultCanonical('food', PaymentType.spent, all),
      isTrue,
    );
    expect(
      CategoryRules.isDefaultCanonical('food', PaymentType.received, all),
      isFalse,
    );
    expect(
      CategoryRules.isDefaultCanonical('crypto', PaymentType.spent, all),
      isFalse,
    );
    expect(CategoryRules.canLinkWorksLike(byId('food')), isFalse);
  });
}
