import '../config/constants.dart';

/// One default category of spec 5.1. Its id is the canonical slug, the same on every phone.
class DefaultCategory {
  const DefaultCategory(
    this.id,
    this.name,
    this.type,
    this.bucket,
    this.countsAsIncome,
    this.colorHex,
  );

  final String id;
  final String name;

  /// spent | received
  final String type;

  /// needs | wants | savings, Spent only.
  final String? bucket;
  final bool countsAsIncome;

  /// Colours from docs/design/ui-direction.md (Koban ringgit-note scheme).
  final String colorHex;
}

const planTargetsId = 'plan';
const defaultNeedsPct = AppConstants.needsPct;
const defaultWantsPct = AppConstants.wantsPct;
const defaultSavingsPct = AppConstants.savingsPct;

/// Shown for a payment with no category. Not a row.
const uncategorizedColorHex = '#9E9E9E';

/// Spec 5.1, in display order (ADR 0022).
const defaultCategories = <DefaultCategory>[
  DefaultCategory('food', 'Food', 'spent', 'wants', false, '#E5483B'),
  DefaultCategory('groceries', 'Groceries', 'spent', 'needs', false, '#2E9E5B'),
  DefaultCategory('transport', 'Transport', 'spent', 'needs', false, '#1F6FE0'),
  DefaultCategory('bills', 'Bills', 'spent', 'needs', false, '#E07A0F'),
  DefaultCategory('shopping', 'Shopping', 'spent', 'wants', false, '#7B4FD6'),
  DefaultCategory('savings', 'Savings', 'spent', 'savings', false, '#2BA36B'),
  DefaultCategory('other', 'Other', 'spent', 'wants', false, '#6B7686'),
  DefaultCategory('income', 'Income', 'received', null, true, '#13804B'),
  DefaultCategory('refund', 'Refunds', 'received', null, false, '#5C6BC0'),
];

/// Default ids removed by ADR 0022, and the default each one merged into.
const retiredCategoryIds = <String, String>{
  'housing': 'bills',
  'health': 'bills',
  'entertainment': 'shopping',
  'transfer_out': 'other',
  'salary': 'income',
  'side_income': 'income',
  'gift_in': 'income',
  'other_income': 'income',
  'repayment': 'refund',
};
