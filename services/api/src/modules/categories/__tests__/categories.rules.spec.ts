import {
  categoryProblems,
  CategoryShape,
  currentCategoryId,
  DEFAULT_CATEGORIES,
  defaultCategoriesOfType,
  effectiveCanonicalId,
  getDefaultCategory,
  isCanonicalIdFor,
  isDefaultCategoryId,
  LEADERBOARD_CATEGORY_TABS,
  RETIRED_CATEGORY_IDS,
} from '../categories.rules';

const custom = (over: Partial<CategoryShape> = {}): CategoryShape => ({
  id: '0193f6c1-0000-7000-8000-000000000001',
  name: 'Kopi',
  type: 'spent',
  bucket: 'wants',
  countsAsIncome: false,
  canonicalId: 'food',
  colorHex: '#E5483B',
  ...over,
});

describe('categories.rules (spec 5.1)', () => {
  it('has the 9 canonical defaults with buckets and income flags (ADR 0022)', () => {
    expect(DEFAULT_CATEGORIES.map((c) => c.id)).toEqual([
      'food',
      'groceries',
      'transport',
      'bills',
      'shopping',
      'savings',
      'other',
      'income',
      'refund',
    ]);
    expect(defaultCategoriesOfType('spent')).toHaveLength(7);
    expect(defaultCategoriesOfType('received')).toHaveLength(2);
    expect(getDefaultCategory('food')).toMatchObject({ name: 'Food', bucket: 'wants' });
    expect(getDefaultCategory('bills')).toMatchObject({ name: 'Bills', bucket: 'needs' });
    expect(getDefaultCategory('groceries')).toMatchObject({ bucket: 'needs', colorHex: '#2E9E5B' });
    expect(getDefaultCategory('savings')?.bucket).toBe('savings');
    // BR-CAT-03: refunds are not income.
    expect(getDefaultCategory('refund')).toMatchObject({ name: 'Refunds', countsAsIncome: false });
    expect(getDefaultCategory('income')?.countsAsIncome).toBe(true);
    expect(new Set(DEFAULT_CATEGORIES.map((c) => c.sortOrder)).size).toBe(9);
  });

  it('ADR 0022: retired ids map to a default of the same type', () => {
    for (const [old, now] of Object.entries(RETIRED_CATEGORY_IDS)) {
      expect(isDefaultCategoryId(old)).toBe(false);
      expect(isDefaultCategoryId(now)).toBe(true);
    }
    expect(currentCategoryId('housing')).toBe('bills');
    expect(currentCategoryId('health')).toBe('bills');
    expect(currentCategoryId('entertainment')).toBe('shopping');
    expect(currentCategoryId('transfer_out')).toBe('other');
    expect(currentCategoryId('gift_in')).toBe('income');
    expect(currentCategoryId('repayment')).toBe('refund');
    expect(currentCategoryId('groceries')).toBe('groceries');
    expect(currentCategoryId(null)).toBeNull();
  });

  it('BR-LB-05: leaderboard tabs are the Spent defaults except Savings', () => {
    expect(LEADERBOARD_CATEGORY_TABS).toEqual([
      'food',
      'groceries',
      'transport',
      'bills',
      'shopping',
      'other',
    ]);
  });

  it('canonical ids', () => {
    expect(isDefaultCategoryId('food')).toBe(true);
    expect(isDefaultCategoryId('kopi')).toBe(false);
    expect(isCanonicalIdFor('food', 'spent')).toBe(true);
    expect(isCanonicalIdFor('food', 'received')).toBe(false);
    expect(effectiveCanonicalId({ id: 'food', canonicalId: null })).toBe('food');
    expect(effectiveCanonicalId({ id: 'x', canonicalId: 'food' })).toBe('food');
  });

  it('BR-CAT-01..04 checks', () => {
    expect(categoryProblems(custom())).toEqual([]);
    expect(categoryProblems(custom({ name: ' ' }))).toHaveLength(1);
    expect(categoryProblems(custom({ name: 'x'.repeat(31) }))).toHaveLength(1);
    expect(categoryProblems(custom({ bucket: null }))).toEqual(['a spent category needs a bucket']);
    expect(
      categoryProblems(custom({ type: 'received', bucket: 'wants', canonicalId: null })),
    ).toEqual(['a received category has no bucket']);
    expect(categoryProblems(custom({ countsAsIncome: true }))).toHaveLength(1);
    expect(categoryProblems(custom({ colorHex: 'red' }))).toHaveLength(1);
    expect(categoryProblems(custom({ canonicalId: 'income' }))).toHaveLength(1);
    expect(categoryProblems(custom({ id: 'food', type: 'received', bucket: null }))).toContain(
      'default category food is a spent category',
    );
    expect(categoryProblems(custom({ id: 'food', canonicalId: 'groceries' }))).toContain(
      'default category food has canonicalId food',
    );
    expect(categoryProblems(custom({ id: 'food', canonicalId: null }))).toEqual([]);
  });
});
