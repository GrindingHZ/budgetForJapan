/**
 * The 17 default categories (spec 5.1), same ids, colours and sort order as the API
 * (services/api/src/modules/categories/categories.rules.ts). A parity test checks them.
 */

export type CategoryType = 'spent' | 'received';
export type Bucket = 'needs' | 'wants' | 'savings';

export interface DefaultCategory {
  id: string;
  name: string;
  type: CategoryType;
  bucket: Bucket | null;
  countsAsIncome: boolean;
  colorHex: string;
  sortOrder: number;
}

const D = (
  id: string, name: string, type: CategoryType, bucket: Bucket | null, countsAsIncome: boolean,
  colorHex: string, sortOrder: number,
): DefaultCategory => ({ id, name, type, bucket, countsAsIncome, colorHex, sortOrder });

export const DEFAULT_CATEGORIES: readonly DefaultCategory[] = [
  D('food', 'Food & Dining', 'spent', 'wants', false, '#E5483B', 0),
  D('groceries', 'Groceries', 'spent', 'needs', false, '#2E9E5B', 1),
  D('transport', 'Transport', 'spent', 'needs', false, '#1F6FE0', 2),
  D('bills', 'Bills & Utilities', 'spent', 'needs', false, '#E07A0F', 3),
  D('housing', 'Rent & Housing', 'spent', 'needs', false, '#8D6E63', 4),
  D('health', 'Health', 'spent', 'needs', false, '#0E9C95', 5),
  D('shopping', 'Shopping', 'spent', 'wants', false, '#7B4FD6', 6),
  D('entertainment', 'Entertainment', 'spent', 'wants', false, '#6E9A12', 7),
  D('transfer_out', 'Transfer to people', 'spent', 'wants', false, '#546E7A', 8),
  D('savings', 'Savings & Investments', 'spent', 'savings', false, '#2BA36B', 9),
  D('other', 'Other', 'spent', 'wants', false, '#6B7686', 10),
  D('salary', 'Salary', 'received', null, true, '#13804B', 11),
  D('side_income', 'Freelance & Side income', 'received', null, true, '#00897B', 12),
  D('gift_in', 'Gifts & Transfers in', 'received', null, true, '#AD1457', 13),
  D('refund', 'Refund', 'received', null, false, '#5C6BC0', 14),
  D('repayment', 'Repayment from people', 'received', null, false, '#7CB342', 15),
  D('other_income', 'Other income', 'received', null, true, '#78909C', 16),
];

const BY_ID = new Map(DEFAULT_CATEGORIES.map((c) => [c.id, c]));

export function getDefaultCategory(id: string): DefaultCategory | undefined {
  return BY_ID.get(id);
}

export function isCanonicalIdFor(canonicalId: string, type: CategoryType): boolean {
  return BY_ID.get(canonicalId)?.type === type;
}

/** The API seeds defaults with the epoch as client updatedAt so a phone's edit always wins. */
export const DEFAULTS_SEEDED_AT_MS = 0;
export const SERVER_DEVICE_ID = 'server';
