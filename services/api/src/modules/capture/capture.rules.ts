import { CategoryType, isCanonicalIdFor } from '../categories/categories.rules';
import { COUNTERPARTY_KINDS, type CounterpartyKind } from '../ai/ai.types';

/** Appendix A: notifications per extract request (TR-AI-14) and field limits. */
export const CAPTURE_EXTRACT_MAX_ITEMS = 20;
export const EXTRACT_ID_MAX = 64;
export const EXTRACT_ID_PATTERN = /^[A-Za-z0-9_-]+$/;
export const EXTRACT_APP_MAX = 200;
export const EXTRACT_TITLE_MAX = 500;
export const EXTRACT_TEXT_MAX = 2000;
export const EXTRACT_COUNTERPARTY_MAX = 120;

/** The holder's own names arrive masked as "[ME]" (BR-AIX-02); they are never the counterparty. */
const ME_MARK = /\[ME\]/i;

export interface Extraction {
  id: string;
  isPayment: boolean;
  type: CategoryType | null;
  amountSen: number | null;
  currency: string | null;
  counterparty: string | null;
  counterpartyKind: CounterpartyKind;
  categoryId: string | null;
  confidence: number;
}

/** The same id sent twice is answered once (first one wins). */
export function dedupeById<T extends { id: string }>(items: T[]): T[] {
  const seen = new Set<string>();
  return items.filter((i) => !seen.has(i.id) && seen.add(i.id));
}

const isType = (v: unknown): v is CategoryType => v === 'spent' || v === 'received';

/**
 * BR-AIX-03: keeps one reading per sent id (the first) and makes every field valid on its
 * own: a category of another type, a negative or fractional amount, an odd currency or a
 * "[ME]" counterparty becomes null; the confidence is clamped to 0..1.
 */
export function validateExtractions(sentIds: string[], results: unknown[]): Extraction[] {
  const sent = new Set(sentIds);
  const done = new Set<string>();
  const out: Extraction[] = [];
  for (const raw of results) {
    if (!raw || typeof raw !== 'object') continue;
    const r = raw as Record<string, unknown>;
    if (typeof r.id !== 'string' || !sent.has(r.id) || done.has(r.id)) continue;
    if (typeof r.isPayment !== 'boolean') continue;
    if (typeof r.confidence !== 'number' || !Number.isFinite(r.confidence)) continue;
    done.add(r.id);
    const type = isType(r.type) ? r.type : null;
    const categoryId =
      type && typeof r.categoryId === 'string' && isCanonicalIdFor(r.categoryId, type)
        ? r.categoryId
        : null;
    const amountSen =
      typeof r.amountSen === 'number' && Number.isSafeInteger(r.amountSen) && r.amountSen >= 0
        ? r.amountSen
        : null;
    const currency =
      typeof r.currency === 'string' && /^[A-Z]{3}$/.test(r.currency) ? r.currency : null;
    const name = typeof r.counterparty === 'string' ? r.counterparty.trim() : '';
    const counterparty =
      name.length === 0 || ME_MARK.test(name) ? null : name.slice(0, EXTRACT_COUNTERPARTY_MAX);
    const counterpartyKind = COUNTERPARTY_KINDS.includes(r.counterpartyKind as CounterpartyKind)
      ? (r.counterpartyKind as CounterpartyKind)
      : 'unknown';
    out.push({
      id: r.id,
      isPayment: r.isPayment,
      type,
      amountSen,
      currency,
      counterparty,
      counterpartyKind,
      categoryId,
      confidence: Math.min(1, Math.max(0, r.confidence)),
    });
  }
  return out;
}
