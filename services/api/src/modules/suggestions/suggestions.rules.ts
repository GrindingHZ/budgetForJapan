import type { CategoryType } from '../categories/categories.rules';
import type { CrowdResult } from './crowd.rules';

/** Appendix A: lookup batch size (TR-SUG-03). */
export const LOOKUP_MAX_ITEMS = 50;
export const COUNTERPARTY_KEY_MAX = 120;

/**
 * Shape of a counterparty key after BR-KEY-01: lower case, single spaces, no punctuation but
 * "&". Letters of any script stay (accents are removed by the app).
 */
export const COUNTERPARTY_KEY_PATTERN = /^[\p{Ll}\p{Lo}\p{Nd}&]+(?: [\p{Ll}\p{Lo}\p{Nd}&]+)*$/u;

export function isCounterpartyKey(key: string): boolean {
  return key.length > 0 && key.length <= COUNTERPARTY_KEY_MAX && COUNTERPARTY_KEY_PATTERN.test(key);
}

export interface LookupItem {
  key: string;
  type: CategoryType;
}

/** Same key + type asked twice is answered once, in first-seen order. */
export function dedupeItems(items: LookupItem[]): LookupItem[] {
  const seen = new Set<string>();
  const out: LookupItem[] = [];
  for (const item of items) {
    const id = `${item.type}:${item.key}`;
    if (seen.has(id)) continue;
    seen.add(id);
    out.push(item);
  }
  return out;
}

export interface CrowdView {
  pickedCanonicalId: string | null;
  voters: number;
  chips: { canonicalId: string; share: number }[];
}

/** The crowd part of a lookup result; null when nobody voted for the key yet. */
export function crowdView(crowd: CrowdResult | undefined): CrowdView | null {
  if (!crowd || crowd.voters === 0) return null;
  return {
    pickedCanonicalId: crowd.pickedCanonicalId,
    voters: crowd.voters,
    chips: crowd.chips.map((c) => ({ canonicalId: c.canonicalId, share: c.share })),
  };
}
