import { createHash } from 'node:crypto';

/**
 * Notification skeletons (ADR 0025). The phone (lib/features/capture/domain/rules/skeleton.dart)
 * must give the same output for every case in packages/api-contract/fixtures/skeleton-vectors.json.
 */

export const SKELETON_VERSION = 'v1';

const AMOUNT_SRC =
  '(?:RM|MYR) ?\\d[\\d,]*(?:\\.\\d+)?|\\d[\\d,]*(?:\\.\\d+)? ?(?:MYR|RM)(?![A-Za-z])';
const AMOUNT_TOKEN = new RegExp(`(?<![A-Za-z0-9])(?:${AMOUNT_SRC})`, 'gi');
const DIGITS = /\d+/g;
const TOKEN = /\{(CP|AMT|N)\}/g;

/**
 * Whitespace collapsed and trimmed; braces become parentheses so only tokens use them, and
 * the private-use characters skeletonOf works with are dropped.
 */
export function prep(s: string | null | undefined): string {
  return (s ?? '')
    .replace(/\s+/g, ' ')
    .trim()
    .replace(/\{/g, '(')
    .replace(/\}/g, ')')
    .replace(/[\uE000-\uE002]/g, '');
}

const escapeRe = (s: string) => s.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&');

/** Whole occurrences of `cp` (lower case): not inside a longer word or number. */
const cpPattern = (cp: string) =>
  new RegExp(`(?<![\\p{L}\\p{N}])${escapeRe(cp)}(?![\\p{L}\\p{N}])`, 'gu');

/**
 * The skeleton of one field: lower case, the counterparty as {CP}, each amount as {AMT} and
 * every other digit run as {N}.
 */
export function skeletonOf(s: string | null | undefined, counterparty?: string | null): string {
  let p = prep(s).toLowerCase();
  const cp = prep(counterparty).toLowerCase();
  if (cp.length >= 2) p = p.replace(cpPattern(cp), '\uE000');
  p = p.replace(AMOUNT_TOKEN, '\uE001').replace(DIGITS, '\uE002');
  return p
    .replace(/\uE000/g, '{CP}')
    .replace(/\uE001/g, '{AMT}')
    .replace(/\uE002/g, '{N}');
}

/** Whether `counterparty` occurs in the title or the text (case and spacing ignored). */
export function counterpartyOccurs(
  title: string | null | undefined,
  text: string,
  counterparty: string,
): boolean {
  const cp = prep(counterparty).toLowerCase();
  if (cp.length < 2) return false;
  const re = cpPattern(cp);
  return [title, text].some((f) => prep(f).toLowerCase().search(re) >= 0);
}

export function templateId(app: string, title: string, body: string): string {
  return createHash('sha256')
    .update(`${SKELETON_VERSION}\n${app}\n${title}\n${body}`)
    .digest('hex');
}

/** Sen of an amount as written ("RM1,234.5" is 123450); null when it is not one. */
export function amountSenOf(written: string): number | null {
  const m = /\d[\d,]*(?:\.\d+)?/.exec(written);
  if (!m) return null;
  const [whole, frac = ''] = m[0].replace(/,/g, '').split('.');
  const sen = Number(whole) * 100 + Number((frac + '00').slice(0, 2));
  return Number.isSafeInteger(sen) ? sen : null;
}

/** The amounts of a field in order of appearance, in sen. */
export function amountsOf(s: string | null | undefined): (number | null)[] {
  return [...prep(s).matchAll(AMOUNT_TOKEN)].map((m) => amountSenOf(m[0]));
}

/**
 * Which {AMT} holds the payment amount: amounts of the text first, then of the title. The
 * first with exactly `amountSen` wins; null when none has it.
 */
export function amountIndexOf(
  title: string | null | undefined,
  text: string,
  amountSen: number,
): number | null {
  const i = [...amountsOf(text), ...amountsOf(title)].indexOf(amountSen);
  return i < 0 ? null : i;
}

/** A field skeleton as an anchored, case-insensitive regex over prep(field). */
export function compileSkeleton(skeleton: string): RegExp {
  let src = '';
  let last = 0;
  for (const m of skeleton.matchAll(TOKEN)) {
    src += escapeRe(skeleton.slice(last, m.index));
    src += m[1] === 'CP' ? '(.+?)' : m[1] === 'AMT' ? `(${AMOUNT_SRC})` : '\\d+';
    last = m.index + m[0].length;
  }
  src += escapeRe(skeleton.slice(last));
  return new RegExp(`^${src}$`, 'i');
}

export interface SkeletonMatch {
  counterparty: string | null;
  amountSen: number | null;
}

/**
 * Reads a notification with a template. null when the title or the text does not fit.
 * The counterparty is the first {CP} of the text, else of the title.
 */
export function matchTemplate(
  template: { title: string; body: string; amountIndex: number | null },
  title: string | null | undefined,
  text: string,
): SkeletonMatch | null {
  const groups = (skeleton: string, value: string) => {
    const m = compileSkeleton(skeleton).exec(prep(value));
    if (!m) return null;
    const kinds = [...skeleton.matchAll(TOKEN)].map((t) => t[1]).filter((k) => k !== 'N');
    const cps: string[] = [];
    const amts: string[] = [];
    kinds.forEach((k, i) => (k === 'CP' ? cps : amts).push(m[i + 1]));
    return { cps, amts };
  };
  const body = groups(template.body, text);
  if (!body) return null;
  const head = groups(template.title, title ?? '');
  if (!head) return null;
  const counterparty = (body.cps[0] ?? head.cps[0])?.trim() || null;
  const amounts = [...body.amts, ...head.amts];
  const i = template.amountIndex;
  const amountSen = i !== null && i < amounts.length ? amountSenOf(amounts[i]) : null;
  return { counterparty, amountSen };
}
