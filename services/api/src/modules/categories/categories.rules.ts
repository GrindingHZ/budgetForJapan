/**
 * Canonical category taxonomy (spec 5.1) and pure category checks (BR-CAT-01..05).
 * Colours: docs/design/ui-direction.md (Koban ringgit-note scheme).
 */

export const CATEGORY_TYPES = ['spent', 'received'] as const;
export type CategoryType = (typeof CATEGORY_TYPES)[number];

export const BUCKETS = ['needs', 'wants', 'savings'] as const;
export type Bucket = (typeof BUCKETS)[number];

export interface DefaultCategory {
  id: string;
  name: string;
  type: CategoryType;
  bucket: Bucket | null;
  countsAsIncome: boolean;
  colorHex: string;
  sortOrder: number;
}

export const DEFAULT_CATEGORIES: readonly DefaultCategory[] = [
  {
    id: 'food',
    name: 'Food & Dining',
    type: 'spent',
    bucket: 'wants',
    countsAsIncome: false,
    colorHex: '#E5483B',
    sortOrder: 0,
  },
  {
    id: 'groceries',
    name: 'Groceries',
    type: 'spent',
    bucket: 'needs',
    countsAsIncome: false,
    colorHex: '#2E9E5B',
    sortOrder: 1,
  },
  {
    id: 'transport',
    name: 'Transport',
    type: 'spent',
    bucket: 'needs',
    countsAsIncome: false,
    colorHex: '#1F6FE0',
    sortOrder: 2,
  },
  {
    id: 'bills',
    name: 'Bills & Utilities',
    type: 'spent',
    bucket: 'needs',
    countsAsIncome: false,
    colorHex: '#E07A0F',
    sortOrder: 3,
  },
  {
    id: 'housing',
    name: 'Rent & Housing',
    type: 'spent',
    bucket: 'needs',
    countsAsIncome: false,
    colorHex: '#8D6E63',
    sortOrder: 4,
  },
  {
    id: 'health',
    name: 'Health',
    type: 'spent',
    bucket: 'needs',
    countsAsIncome: false,
    colorHex: '#0E9C95',
    sortOrder: 5,
  },
  {
    id: 'shopping',
    name: 'Shopping',
    type: 'spent',
    bucket: 'wants',
    countsAsIncome: false,
    colorHex: '#7B4FD6',
    sortOrder: 6,
  },
  {
    id: 'entertainment',
    name: 'Entertainment',
    type: 'spent',
    bucket: 'wants',
    countsAsIncome: false,
    colorHex: '#6E9A12',
    sortOrder: 7,
  },
  {
    id: 'transfer_out',
    name: 'Transfer to people',
    type: 'spent',
    bucket: 'wants',
    countsAsIncome: false,
    colorHex: '#546E7A',
    sortOrder: 8,
  },
  {
    id: 'savings',
    name: 'Savings & Investments',
    type: 'spent',
    bucket: 'savings',
    countsAsIncome: false,
    colorHex: '#2BA36B',
    sortOrder: 9,
  },
  {
    id: 'other',
    name: 'Other',
    type: 'spent',
    bucket: 'wants',
    countsAsIncome: false,
    colorHex: '#6B7686',
    sortOrder: 10,
  },
  {
    id: 'salary',
    name: 'Salary',
    type: 'received',
    bucket: null,
    countsAsIncome: true,
    colorHex: '#13804B',
    sortOrder: 11,
  },
  {
    id: 'side_income',
    name: 'Freelance & Side income',
    type: 'received',
    bucket: null,
    countsAsIncome: true,
    colorHex: '#00897B',
    sortOrder: 12,
  },
  {
    id: 'gift_in',
    name: 'Gifts & Transfers in',
    type: 'received',
    bucket: null,
    countsAsIncome: true,
    colorHex: '#AD1457',
    sortOrder: 13,
  },
  {
    id: 'refund',
    name: 'Refund',
    type: 'received',
    bucket: null,
    countsAsIncome: false,
    colorHex: '#5C6BC0',
    sortOrder: 14,
  },
  {
    id: 'repayment',
    name: 'Repayment from people',
    type: 'received',
    bucket: null,
    countsAsIncome: false,
    colorHex: '#7CB342',
    sortOrder: 15,
  },
  {
    id: 'other_income',
    name: 'Other income',
    type: 'received',
    bucket: null,
    countsAsIncome: true,
    colorHex: '#78909C',
    sortOrder: 16,
  },
];

/** Colour for payments with no category. */
export const UNCATEGORIZED_COLOR = '#9E9E9E';
export const UNCATEGORIZED_TAB = 'uncategorized';

export const CATEGORY_NAME_MAX = 30;

/** Leaderboard category tabs (BR-LB-05): every default Spent category except Savings. */
export const LEADERBOARD_CATEGORY_TABS: readonly string[] = DEFAULT_CATEGORIES.filter(
  (c) => c.type === 'spent' && c.bucket !== 'savings',
).map((c) => c.id);

const BY_ID = new Map(DEFAULT_CATEGORIES.map((c) => [c.id, c]));

export function getDefaultCategory(id: string): DefaultCategory | undefined {
  return BY_ID.get(id);
}

export function isDefaultCategoryId(id: string): boolean {
  return BY_ID.has(id);
}

export function defaultCategoriesOfType(type: CategoryType): DefaultCategory[] {
  return DEFAULT_CATEGORIES.filter((c) => c.type === type);
}

/** A canonical id is valid for a category only when it is a default of the same type. */
export function isCanonicalIdFor(canonicalId: string, type: CategoryType): boolean {
  return BY_ID.get(canonicalId)?.type === type;
}

export interface CategoryShape {
  id: string;
  name: string;
  type: CategoryType;
  bucket: Bucket | null;
  countsAsIncome: boolean;
  canonicalId: string | null;
  colorHex: string;
}

/**
 * Checks one category record. Returns a list of problems (empty = valid).
 * BR-CAT-01 type, BR-CAT-02 bucket for Spent only, BR-CAT-03 income flag for Received only,
 * BR-CAT-04 name and canonical link. A default id keeps its own type and canonical id.
 */
export function categoryProblems(c: CategoryShape): string[] {
  const problems: string[] = [];
  const name = c.name.trim();
  if (name.length < 1 || name.length > CATEGORY_NAME_MAX) {
    problems.push(`name must be 1-${CATEGORY_NAME_MAX} characters`);
  }
  if (c.type === 'spent' && c.bucket === null) problems.push('a spent category needs a bucket');
  if (c.type === 'received' && c.bucket !== null)
    problems.push('a received category has no bucket');
  if (c.type === 'spent' && c.countsAsIncome)
    problems.push('a spent category cannot count as income');
  if (!/^#[0-9A-Fa-f]{6}$/.test(c.colorHex)) problems.push('colorHex must look like #RRGGBB');
  const def = getDefaultCategory(c.id);
  if (def) {
    if (def.type !== c.type) problems.push(`default category ${c.id} is a ${def.type} category`);
    if (c.canonicalId !== null && c.canonicalId !== c.id) {
      problems.push(`default category ${c.id} has canonicalId ${c.id}`);
    }
  } else if (c.canonicalId !== null && !isCanonicalIdFor(c.canonicalId, c.type)) {
    problems.push('canonicalId must be a default category of the same type');
  }
  return problems;
}

/** The canonical id a category contributes (defaults are their own canonical id). */
export function effectiveCanonicalId(c: { id: string; canonicalId: string | null }): string | null {
  if (isDefaultCategoryId(c.id)) return c.id;
  return c.canonicalId;
}
