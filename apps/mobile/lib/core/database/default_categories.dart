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

/// Spec 5.1, in display order.
const defaultCategories = <DefaultCategory>[
  DefaultCategory('food', 'Food & Dining', 'spent', 'wants', false, '#E5483B'),
  DefaultCategory('groceries', 'Groceries', 'spent', 'needs', false, '#2E9E5B'),
  DefaultCategory('transport', 'Transport', 'spent', 'needs', false, '#1F6FE0'),
  DefaultCategory(
    'bills',
    'Bills & Utilities',
    'spent',
    'needs',
    false,
    '#E07A0F',
  ),
  DefaultCategory(
    'housing',
    'Rent & Housing',
    'spent',
    'needs',
    false,
    '#8D6E63',
  ),
  DefaultCategory('health', 'Health', 'spent', 'needs', false, '#0E9C95'),
  DefaultCategory('shopping', 'Shopping', 'spent', 'wants', false, '#7B4FD6'),
  DefaultCategory(
    'entertainment',
    'Entertainment',
    'spent',
    'wants',
    false,
    '#6E9A12',
  ),
  DefaultCategory(
    'transfer_out',
    'Transfer to people',
    'spent',
    'wants',
    false,
    '#546E7A',
  ),
  DefaultCategory(
    'savings',
    'Savings & Investments',
    'spent',
    'savings',
    false,
    '#2BA36B',
  ),
  DefaultCategory('other', 'Other', 'spent', 'wants', false, '#6B7686'),
  DefaultCategory('salary', 'Salary', 'received', null, true, '#13804B'),
  DefaultCategory(
    'side_income',
    'Freelance & Side income',
    'received',
    null,
    true,
    '#00897B',
  ),
  DefaultCategory(
    'gift_in',
    'Gifts & Transfers in',
    'received',
    null,
    true,
    '#AD1457',
  ),
  DefaultCategory('refund', 'Refund', 'received', null, false, '#5C6BC0'),
  DefaultCategory(
    'repayment',
    'Repayment from people',
    'received',
    null,
    false,
    '#7CB342',
  ),
  DefaultCategory(
    'other_income',
    'Other income',
    'received',
    null,
    true,
    '#78909C',
  ),
];
