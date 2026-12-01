import type { CategoryType } from '../categories/categories.rules';
import type { CategoryGuessAnswer, CategoryGuesser, RawCategoryGuess } from './ai.types';

export const FAKE_MODEL = 'fake';

/** Exact keys first, then whole-word patterns, then the fallback (low confidence). */
const EXACT: Record<string, { categoryId: string; confidence: number }> = {
  'kedai runcit ah seng': { categoryId: 'groceries', confidence: 0.62 },
};

const SPENT_PATTERNS: { pattern: RegExp; categoryId: string; confidence: number }[] = [
  {
    pattern: /\b(kopi|kopitiam|cafe|coffee|restoran|restaurant|nasi|bakery)\b/,
    categoryId: 'food',
    confidence: 0.85,
  },
  { pattern: /\b(petrol|shell|petronas|caltex)\b/, categoryId: 'transport', confidence: 0.9 },
  { pattern: /\b(grocer|mart|supermarket|speedmart)\b/, categoryId: 'groceries', confidence: 0.8 },
  { pattern: /\b(pharmacy|farmasi|clinic|klinik)\b/, categoryId: 'health', confidence: 0.8 },
];

const RECEIVED_PATTERNS: { pattern: RegExp; categoryId: string; confidence: number }[] = [
  { pattern: /\b(refund|reversal|cashback)\b/, categoryId: 'refund', confidence: 0.8 },
  { pattern: /\b(payroll|salary|gaji)\b/, categoryId: 'salary', confidence: 0.75 },
];

/** Deterministic table guesser for local runs and tests (AI_PROVIDER=fake, TR-AI-01). */
export class FakeCategoryGuesser implements CategoryGuesser {
  async guess(type: CategoryType, keys: string[]): Promise<CategoryGuessAnswer | null> {
    return { model: FAKE_MODEL, results: keys.map((key) => fakeGuess(type, key)) };
  }
}

export function fakeGuess(type: CategoryType, key: string): RawCategoryGuess {
  const exact = EXACT[key];
  if (exact && type === 'spent') return { key, ...exact };
  const patterns = type === 'spent' ? SPENT_PATTERNS : RECEIVED_PATTERNS;
  const hit = patterns.find((p) => p.pattern.test(key));
  if (hit) return { key, categoryId: hit.categoryId, confidence: hit.confidence };
  return { key, categoryId: type === 'spent' ? 'other' : 'other_income', confidence: 0.3 };
}
