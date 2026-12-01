import {
  categoryProblems,
  CategoryShape,
  DEFAULT_CATEGORIES,
  defaultCategoriesOfType,
  effectiveCanonicalId,
  getDefaultCategory,
  isCanonicalIdFor,
  isDefaultCategoryId,
  LEADERBOARD_CATEGORY_TABS,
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
  it('has the 17 canonical defaults with buckets and income flags', () => {
    expect(DEFAULT_CATEGORIES).toHaveLength(17);
    expect(defaultCategoriesOfType('spent')).toHaveLength(11);
    expect(defaultCategoriesOfType('received')).toHaveLength(6);
    expect(getDefaultCategory('groceries')).toMatchObject({ bucket: 'needs', colorHex: '#2E9E5B' });
    expect(getDefaultCategory('savings')?.bucket).toBe('savings');
    // BR-CAT-03: refund and repayment are not income.
    expect(getDefaultCategory('refund')?.countsAsIncome).toBe(false);
    expect(getDefaultCategory('repayment')?.countsAsIncome).toBe(false);
    expect(getDefaultCategory('salary')?.countsAsIncome).toBe(true);
    expect(new Set(DEFAULT_CATEGORIES.map((c) => c.sortOrder)).size).toBe(17);
  });

  it('BR-LB-05: leaderboard tabs are the Spent defaults except Savings', () => {
    expect(LEADERBOARD_CATEGORY_TABS).toEqual([
      'food',
      'groceries',
      'transport',
      'bills',
      'housing',
      'health',
      'shopping',
      'entertainment',
      'transfer_out',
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
    expect(categoryProblems(custom({ canonicalId: 'salary' }))).toHaveLength(1);
    expect(categoryProblems(custom({ id: 'food', type: 'received', bucket: null }))).toContain(
      'default category food is a spent category',
    );
    expect(categoryProblems(custom({ id: 'food', canonicalId: 'groceries' }))).toContain(
      'default category food has canonicalId food',
    );
    expect(categoryProblems(custom({ id: 'food', canonicalId: null }))).toEqual([]);
  });
});
