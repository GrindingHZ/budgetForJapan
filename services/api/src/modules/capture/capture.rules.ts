import { CategoryType, isCanonicalIdFor } from '../categories/categories.rules';
import { COUNTERPARTY_KINDS, type CounterpartyKind } from '../ai/ai.types';
import type { TemplateStatus } from './entities/capture-template.entity';
import {
  amountIndexOf,
  counterpartyOccurs,
  matchTemplate,
  skeletonOf,
  templateId,
  type SkeletonMatch,
} from './skeleton';

/** Appendix A: notifications per extract request (TR-AI-14) and field limits. */
export const CAPTURE_EXTRACT_MAX_ITEMS = 20;
export const EXTRACT_ID_MAX = 64;
export const EXTRACT_ID_PATTERN = /^[A-Za-z0-9_-]+$/;
export const EXTRACT_APP_MAX = 200;
export const EXTRACT_TITLE_MAX = 500;
export const EXTRACT_TEXT_MAX = 2000;
export const EXTRACT_CHANNEL_MAX = 200;
export const EXTRACT_COUNTERPARTY_MAX = 120;

/** ADR 0025 learned templates. */
export const TEMPLATE_TRUST_VOTERS = 3;
export const TEMPLATE_REJECT_VOTES = 3;
export const PROMO_CHANNEL_NON_PAYMENTS = 5;
export const TEMPLATE_STORE_CONFIDENCE = 0.7;
export const TRUSTED_TEMPLATE_CONFIDENCE = 0.9;
export const CAPTURE_FEEDBACK_MAX_ITEMS = 50;
export const CANDIDATE_EXPIRY_DAYS = 30;
export const AI_USAGE_RETENTION_DAYS = 7;
export const TEMPLATE_ID_PATTERN = /^[0-9a-f]{64}$/;
/** Per-app template cache in this process; writes here invalidate it. */
export const TEMPLATE_CACHE_MS = 60_000;
export const GLOBAL_USAGE_SCOPE = 'global';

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

export const EXTRACTION_SOURCES = ['template', 'ai'] as const;
export type ExtractionSource = (typeof EXTRACTION_SOURCES)[number];

export interface ExtractionResult extends Extraction {
  source: ExtractionSource;
  /** The template that answered or was learned from this reading; null when none. */
  templateId: string | null;
}

/** A template as the extract flow uses it. */
export interface TemplateVerdict {
  id: string;
  app: string;
  title: string;
  body: string;
  isPayment: boolean;
  type: CategoryType | null;
  counterpartyKind: CounterpartyKind;
  categoryId: string | null;
  amountIndex: number | null;
  confidence: number;
}

export interface ActiveTemplate extends TemplateVerdict {
  status: Exclude<TemplateStatus, 'rejected'>;
}

/** The same id sent twice is answered once (first one wins). */
export function dedupeById<T extends { id: string }>(items: T[]): T[] {
  const seen = new Set<string>();
  return items.filter((i) => !seen.has(i.id) && seen.add(i.id));
}

const isType = (v: unknown): v is CategoryType => v === 'spent' || v === 'received';

/** ADR 0025: the API derives the currency; every amount it reads is in ringgit. */
export const currencyOf = (amountSen: number | null): string | null =>
  amountSen === null ? null : 'MYR';

/** Trimmed and cut to 120; "[ME]" or empty becomes null. */
export function cleanCounterparty(name: unknown): string | null {
  const n = typeof name === 'string' ? name.trim() : '';
  return n.length === 0 || ME_MARK.test(n) ? null : n.slice(0, EXTRACT_COUNTERPARTY_MAX);
}

/**
 * BR-AIX-03: keeps one reading per sent id (the first) and makes every field valid on its
 * own: a category of another type, a negative or fractional amount or a "[ME]" counterparty
 * becomes null; the confidence is clamped to 0..1. The currency follows the amount.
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
    const counterpartyKind = COUNTERPARTY_KINDS.includes(r.counterpartyKind as CounterpartyKind)
      ? (r.counterpartyKind as CounterpartyKind)
      : 'unknown';
    out.push({
      id: r.id,
      isPayment: r.isPayment,
      type,
      amountSen,
      currency: currencyOf(amountSen),
      counterparty: cleanCounterparty(r.counterparty),
      counterpartyKind,
      categoryId,
      confidence: Math.min(1, Math.max(0, r.confidence)),
    });
  }
  return out;
}

/**
 * ADR 0025: a spending wording with a shop in it ("you have paid {AMT} to {CP}.") is shared by
 * every shop, so it keeps no category: the phone suggests one from the shop. A wording without a
 * shop ("your ride is complete...") or a received one ("{AMT} received from {CP}") keeps the
 * category the AI gave.
 */
function shopWording(type: string | null, hasCounterparty: boolean): boolean {
  return type === 'spent' && hasCounterparty;
}

/** ADR 0025: the answer a template gives for a notification it matched. */
export function answerFromTemplate(
  id: string,
  t: ActiveTemplate,
  match: SkeletonMatch,
): ExtractionResult {
  return {
    id,
    isPayment: t.isPayment,
    type: t.type,
    amountSen: match.amountSen,
    currency: currencyOf(match.amountSen),
    counterparty: cleanCounterparty(match.counterparty),
    counterpartyKind: t.counterpartyKind,
    // A shop's category belongs to the shop, not to the wording (templates stored before this
    // rule may still carry one).
    categoryId: shopWording(t.type, match.counterparty !== null) ? null : t.categoryId,
    confidence: t.status === 'trusted' ? TRUSTED_TEMPLATE_CONFIDENCE : t.confidence,
    source: 'template',
    templateId: t.id,
  };
}

/**
 * ADR 0025: the candidate an AI reading teaches, or null. Needs confidence >= 0.7; a payment
 * also needs a type and an amount found in the text, and its counterparty (if any) must occur
 * there. A non-payment whose counterparty does not occur is learned without it. The built
 * template must read the notification back to the same amount.
 */
export function candidateFrom(
  item: { app: string; title: string | null; text: string },
  r: Extraction,
): TemplateVerdict | null {
  if (r.confidence < TEMPLATE_STORE_CONFIDENCE) return null;
  let cp = r.counterparty;
  if (cp !== null && !counterpartyOccurs(item.title, item.text, cp)) {
    if (r.isPayment) return null;
    cp = null;
  }
  let amountIndex: number | null = null;
  if (r.isPayment) {
    if (r.type === null || r.amountSen === null) return null;
    amountIndex = amountIndexOf(item.title, item.text, r.amountSen);
    if (amountIndex === null) return null;
  }
  const title = skeletonOf(item.title, cp);
  const body = skeletonOf(item.text, cp);
  const draft: TemplateVerdict = {
    id: templateId(item.app, title, body),
    app: item.app,
    title,
    body,
    isPayment: r.isPayment,
    type: r.isPayment ? r.type : null,
    counterpartyKind: r.counterpartyKind,
    categoryId: r.isPayment && !shopWording(r.type, cp !== null) ? r.categoryId : null,
    amountIndex,
    confidence: r.confidence,
  };
  const back = matchTemplate(draft, item.title, item.text);
  if (!back || (r.isPayment && back.amountSen !== r.amountSen)) return null;
  return draft;
}

/** ADR 0025: a candidate is trusted once enough distinct voters have seen it. */
export function shouldTrust(status: TemplateStatus, seenVoters: number): boolean {
  return status === 'candidate' && seenVoters >= TEMPLATE_TRUST_VOTERS;
}

/** ADR 0025: rejected when at least 3 votes disagree and they outnumber the agreeing ones. */
export function shouldReject(votes: { agree: number; disagree: number }): boolean {
  return votes.disagree >= TEMPLATE_REJECT_VOTES && votes.disagree > votes.agree;
}

/** ADR 0025: 5 or more non-payment templates and no payment template. */
export function isPromoChannel(stats: { payments: number; nonPayments: number }): boolean {
  return stats.payments === 0 && stats.nonPayments >= PROMO_CHANNEL_NON_PAYMENTS;
}

/** How many of `wanted` AI reads fit in what is left of both daily quotas. */
export function quotaAllowance(
  wanted: number,
  used: { user: number; global: number },
  limits: { user: number; global: number },
): number {
  return Math.max(0, Math.min(wanted, limits.user - used.user, limits.global - used.global));
}

/** The quota day: the UTC date, YYYY-MM-DD. */
export const utcDay = (instant: Date): string => instant.toISOString().slice(0, 10);
