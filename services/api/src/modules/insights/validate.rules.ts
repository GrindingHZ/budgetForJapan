import { DEFAULT_CATEGORIES } from '../categories/categories.rules';
import { MONTH_NAMES } from './format.rules';

/**
 * TR-AI-12 / BR-INS-03: checks an AI summary in code. Returns the problems (empty = pass).
 * Problem texts go back to the AI in the retry, so they never quote a person name.
 */

export const SUMMARY_MIN_SENTENCES = 2;
export const SUMMARY_MAX_SENTENCES = 4;
export const SUMMARY_MAX_WORDS = 120;
export const SUMMARY_MIN_FACTS = 2;

const WEEKDAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/** Words that may be capitalised without being in the facts. */
export const ALLOWED_WORDS: readonly string[] = [
  'Needs',
  'Wants',
  'Savings',
  'RM',
  'Total',
  ...WEEKDAYS,
  ...WEEKDAYS.map((d) => `${d}s`),
  ...MONTH_NAMES,
];

/** Ordinary sentence openers: their capital letter does not make a name. */
const SENTENCE_STARTERS = new Set([
  'A',
  'An',
  'And',
  'Also',
  'As',
  'At',
  'Both',
  'But',
  'By',
  'During',
  'For',
  'From',
  'In',
  'It',
  'Its',
  'Last',
  'Most',
  'Much',
  'Of',
  'On',
  'Over',
  'Overall',
  'Spending',
  'That',
  'The',
  'These',
  'This',
  'Those',
  'Together',
  'While',
  'With',
  'Your',
]);

/** Second-person advice and suggestions (BR-INS-03: no advice beyond the facts). */
export const BANNED_PHRASES: readonly string[] = [
  'you should',
  'you could',
  'you might want',
  'consider investing',
  'consider',
  'try to',
  'we recommend',
  'i recommend',
  'make sure',
  "don't forget",
  'remember to',
];

export interface ValidatableFact {
  id: string;
  display: string[];
  names: string[];
}

function escapeRegExp(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** Whole-phrase match: not preceded or followed by a letter or digit. */
function phraseRegExp(phrase: string, flags: string): RegExp {
  return new RegExp(`(?<![\\p{L}\\p{N}])${escapeRegExp(phrase)}(?![\\p{L}\\p{N}])`, flags);
}

export function countSentences(summary: string): number {
  return summary
    .split(/[.?!](?:\s+|$)/)
    .map((s) => s.trim())
    .filter((s) => s.length > 0).length;
}

export function countWords(summary: string): number {
  return summary.trim().split(/\s+/).filter(Boolean).length;
}

const MASK = ' § ';
const MONTH_YEAR = new RegExp(`(?:${MONTH_NAMES.join('|')}) \\d{4}`, 'g');
const MONEY = /-?RM ?\d[\d,]*(?:\.\d+)?/g;
const PERCENT = /-?\d[\d,]*(?:\.\d+)?\s?%/g;
const NUMBER = /\d[\d,]*(?:\.\d+)?/g;

function stripTrailingComma(s: string): string {
  return s.replace(/,+$/, '');
}

/** Every number (money, %, integers, month-year) must be one of the facts' strings. */
function numberProblems(masked: string, display: Set<string>): string[] {
  const problems: string[] = [];
  let rest = masked;
  const take = (re: RegExp, ok: (token: string) => boolean) => {
    rest = rest.replace(re, (m) => {
      const token = stripTrailingComma(m.trim());
      if (!ok(token)) problems.push(`unknown number "${token}"`);
      return MASK;
    });
  };
  // Known month labels were masked with the names; any month-year left is unknown.
  take(MONTH_YEAR, () => false);
  take(MONEY, (t) => display.has(t));
  take(PERCENT, (t) => display.has(t) || display.has(t.replace(/\s+/g, '')));
  take(NUMBER, (t) => display.has(t));
  return problems;
}

function isCapitalised(word: string): boolean {
  return /^\p{Lu}/u.test(word);
}

/** Capitalised multi-word names not in the facts, and default category names not in them. */
function nameProblems(masked: string, persons: string[]): string[] {
  const problems: string[] = [];
  const allowed = new Set(ALLOWED_WORDS);
  const quote = (name: string) =>
    persons.some((p) => phraseRegExp(p, 'iu').test(name)) ? null : name;
  for (const sentence of masked.split(/(?<=[.?!])\s+/)) {
    const words = sentence
      .split(/\s+/)
      .map((w) => w.replace(/^[("'“‘]+|[)"'”’,;:.?!]+$/g, ''))
      .filter((w) => w.length > 0);
    let run: string[] = [];
    let runStart = -1;
    const flush = () => {
      let r = run;
      if (runStart === 0 && r.length > 0 && SENTENCE_STARTERS.has(r[0])) r = r.slice(1);
      const real = r.filter((w) => w !== '&');
      if (real.length >= 2) {
        const name = r.join(' ');
        const q = quote(name);
        problems.push(q === null ? 'uses a name that is not in the facts' : `unknown name "${q}"`);
      }
      run = [];
      runStart = -1;
    };
    words.forEach((w, i) => {
      if ((isCapitalised(w) && !allowed.has(w)) || (w === '&' && run.length > 0)) {
        if (run.length === 0) runStart = i;
        run.push(w);
      } else flush();
    });
    flush();
    // A category name the facts do not mention (sentence openers excluded).
    for (const c of DEFAULT_CATEGORIES) {
      if (allowed.has(c.name)) continue;
      const re = phraseRegExp(c.name, 'gu');
      for (const m of sentence.matchAll(re)) {
        if ((m.index ?? 0) > 0) problems.push(`category name "${c.name}" is not in the facts`);
      }
    }
  }
  return problems;
}

/**
 * validateSummary(summary, factIdsUsed, facts, personNames). personNames: the user's
 * person-class counterparty names of the month, their display name, username and email.
 */
export function validateSummary(
  summary: string,
  factIdsUsed: string[],
  facts: ValidatableFact[],
  personNames: string[],
): string[] {
  const problems: string[] = [];

  // Length.
  const sentences = countSentences(summary);
  if (sentences < SUMMARY_MIN_SENTENCES || sentences > SUMMARY_MAX_SENTENCES) {
    problems.push(
      `must be ${SUMMARY_MIN_SENTENCES} to ${SUMMARY_MAX_SENTENCES} sentences (found ${sentences})`,
    );
  }
  const words = countWords(summary);
  if (words > SUMMARY_MAX_WORDS) {
    problems.push(`must be at most ${SUMMARY_MAX_WORDS} words (found ${words})`);
  }

  // Facts used.
  const known = new Set(facts.map((f) => f.id));
  const used = [...new Set(factIdsUsed)];
  if (used.length < SUMMARY_MIN_FACTS) {
    problems.push(`must use at least ${SUMMARY_MIN_FACTS} facts (factIdsUsed)`);
  }
  for (const id of used) {
    if (!known.has(id)) {
      problems.push(
        /^[A-Za-z0-9_]{1,10}$/.test(id) ? `unknown fact id "${id}"` : 'unknown fact id',
      );
    }
  }

  // Names are masked first so digits inside them ("99 Speedmart") are not numbers.
  const names = [...new Set(facts.flatMap((f) => f.names))]
    .filter((n) => n.trim().length > 0)
    .sort((a, b) => b.length - a.length);
  let masked = summary;
  for (const n of names) masked = masked.replace(phraseRegExp(n, 'gu'), MASK);

  const display = new Set(facts.flatMap((f) => f.display));
  const persons = personNames.map((p) => p.trim()).filter((p) => p.length >= 2);
  problems.push(...numberProblems(masked, display));
  problems.push(...nameProblems(masked, persons));

  // Style.
  if (summary.includes('!')) problems.push('no exclamation marks');
  if (/\p{Extended_Pictographic}/u.test(summary)) problems.push('no emoji');
  const lower = summary.toLowerCase();
  for (const phrase of BANNED_PHRASES) {
    if (phraseRegExp(phrase, 'u').test(lower)) problems.push(`no advice ("${phrase}")`);
  }

  // Privacy: never a person counterparty, the user's name or email.
  if (persons.some((p) => phraseRegExp(p, 'iu').test(summary))) {
    problems.push("must not mention a person's name or the user's details");
  }

  return [...new Set(problems)];
}
