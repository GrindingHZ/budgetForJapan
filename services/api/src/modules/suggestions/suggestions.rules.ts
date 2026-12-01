import { CategoryType, isCanonicalIdFor } from '../categories/categories.rules';
import type { CrowdResult } from './crowd.rules';

/** Appendix A: lookup batch size (TR-SUG-03), AI chip threshold (BR-AIG-03), cache (BR-AIG-05). */
export const LOOKUP_MAX_ITEMS = 50;
export const AI_MIN_CONFIDENCE_MILLI = 500;
export const AI_CACHE_DAYS = 30;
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

/** Confidence in thousandths, truncated (numeric(4,3) storage; 0.4999 stays below 0.5). */
export function toMilli(confidence: number): number {
  return Math.floor(Math.round(confidence * 1_000_000) / 1000);
}

export function milliToString(milli: number): string {
  return (milli / 1000).toFixed(3);
}

export interface ValidGuess {
  key: string;
  canonicalId: string;
  /** Thousandths, 0..1000. */
  confidenceMilli: number;
}

/**
 * TR-AI-08 / BR-AIG-03: keeps only answers for keys that were sent (first answer per key),
 * with a confidence in [0, 1] and a default canonical id of the asked type. A shop is never
 * "Transfer to people". The result may still be below the chip threshold.
 */
export function validateGuesses(
  type: CategoryType,
  sentKeys: string[],
  results: { key: unknown; categoryId: unknown; confidence: unknown }[],
): ValidGuess[] {
  const sent = new Set(sentKeys);
  const done = new Set<string>();
  const out: ValidGuess[] = [];
  for (const r of results) {
    if (typeof r.key !== 'string' || !sent.has(r.key) || done.has(r.key)) continue;
    if (typeof r.categoryId !== 'string' || !isCanonicalIdFor(r.categoryId, type)) continue;
    if (type === 'spent' && r.categoryId === 'transfer_out') continue;
    if (typeof r.confidence !== 'number' || !Number.isFinite(r.confidence)) continue;
    if (r.confidence < 0 || r.confidence > 1) continue;
    done.add(r.key);
    out.push({ key: r.key, canonicalId: r.categoryId, confidenceMilli: toMilli(r.confidence) });
  }
  return out;
}

/** BR-AIG-03: a chip only from 0.5 up (integer thousandths, TR-SUG-04). */
export function isAiChip(confidenceMilli: number): boolean {
  return confidenceMilli >= AI_MIN_CONFIDENCE_MILLI;
}

/** BR-AIG-01: the AI guess runs only when the crowd picked nothing. */
export function needsAiGuess(crowd: CrowdResult | undefined): boolean {
  return !crowd?.pickedCanonicalId;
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
