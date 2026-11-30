/**
 * Counterparty name cleaning (BR-CAP-07), key (BR-KEY-01), class (BR-KEY-02) and own transfer
 * (BR-OWN-01), ported 1:1 from the phone (apps/mobile/lib/features/capture/domain/rules) so seeded
 * payments carry exactly the key and class the phone would have stored.
 */

export type CounterpartyClass = 'business' | 'person' | 'unknown';
/** The exact rule's kind (BR-KEY-02 second check); null when the rule does not say. */
export type RuleKind = 'business' | 'person' | 'merchantPayment' | null;

/** Appendix A business words (whole words, any case). */
export const BUSINESS_WORDS: readonly string[] = [
  'SDN BHD', 'SDN. BHD.', 'S/B', 'BHD', 'BERHAD', 'PLT', 'ENTERPRISE', 'ENT', 'TRADING',
  'RESOURCES', 'HOLDINGS', 'RESTORAN', 'RESTAURANT', 'CAFE', 'CAFÉ', 'KOPITIAM', 'BAKERY',
  'MART', 'MINIMARKET', 'SUPERMARKET', 'HYPERMARKET', 'STORE', 'SHOP', 'KEDAI', 'PHARMACY',
  'FARMASI', 'CLINIC', 'KLINIK', 'HOSPITAL', 'HOTEL', 'STATION', 'PETRONAS', 'SHELL', 'PETRON',
  'CALTEX', 'BHPETROL', 'GRAB', 'FOODPANDA', 'SHOPEE', 'LAZADA', 'TNB', 'UNIFI', 'MAXIS',
  'CELCOMDIGI', 'U MOBILE', 'ASTRO',
];

/** Appendix A personal-name markers. */
export const PERSON_MARKERS: readonly string[] = ['BIN', 'BINTI', 'BTE', 'BT', 'A/L', 'A/P', 'ANAK'];

const ACCENTS: Readonly<Record<string, string>> = {
  à: 'a', á: 'a', â: 'a', ã: 'a', ä: 'a', å: 'a', ā: 'a', ç: 'c', č: 'c', è: 'e', é: 'e',
  ê: 'e', ë: 'e', ē: 'e', ì: 'i', í: 'i', î: 'i', ï: 'i', ī: 'i', ñ: 'n', ò: 'o', ó: 'o',
  ô: 'o', õ: 'o', ö: 'o', ø: 'o', ō: 'o', ù: 'u', ú: 'u', û: 'u', ü: 'u', ū: 'u', ý: 'y',
  ÿ: 'y', ß: 'ss', æ: 'ae', œ: 'oe',
};

function escapeRegExp(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&');
}

function wordsPattern(words: readonly string[]): RegExp {
  const alternatives = words.map(escapeRegExp).join('|');
  return new RegExp(`(?<![\\p{L}\\p{N}])(?:${alternatives})(?![\\p{L}\\p{N}])`, 'iu');
}

const BUSINESS_RE = wordsPattern(BUSINESS_WORDS);
const PERSON_RE = wordsPattern(PERSON_MARKERS);

/** Kotlin String.trim(chars). */
function trimChars(s: string, chars: string): string {
  let start = 0;
  let end = s.length;
  while (start < end && chars.includes(s[start] as string)) start++;
  while (end > start && chars.includes(s[end - 1] as string)) end--;
  return s.substring(start, end);
}

const TRAILING_JUNK: readonly RegExp[] = [
  /\s+with\s+your\b.*$/i,
  /\s+using\s+your\b.*$/i,
  /\s+via\s+your\b.*$/i,
  /\s+from\s+your\s+(?:maybank|cimb|rhb|hlb|public|bank|debit|credit|visa|mastercard|card|account)\b.*$/i,
  /\s+ending\s+with\s+\d+.*$/i,
  /\s+ending\s+\*+\d+.*$/i,
  /\s+\(\s*(?:ref|txn|transaction|auth).*$/i,
  /\s+ref(?:erence)?[\s.:#].*$/i,
];
const MONTHS = 'jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec';
const DATE_TIME: readonly RegExp[] = [
  /[\s,]*\b\d{1,2}:\d{2}(?::\d{2})?(?:\s*[ap]m)?\b/gi,
  /(?:\s+on)?\s+\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b/gi,
  new RegExp(`(?:\\s+on)?\\s+\\d{1,2}\\s+(?:${MONTHS})[a-z]*\\.?,?\\s+\\d{2,4}\\b`, 'gi'),
];

/** BR-CAP-07 (MerchantNormalizer.clean): null when blank or shorter than 2 characters. */
export function cleanName(raw: string | null | undefined): string | null {
  if (raw === null || raw === undefined || raw.trim() === '') return null;
  let value = trimChars(raw.trim(), '"\'“”‘’').trim();
  for (const p of DATE_TIME) value = value.replace(p, '').trim();
  for (const p of TRAILING_JUNK) value = value.replace(p, '').trim();
  value = trimChars(value, '-:·•,;|').replace(/\s{2,}/g, ' ').trim();
  return value.length >= 2 ? value : null;
}

const BRANCH = /\s-\s|\s@\s|\s\|\s|\(/;
const LEGAL_ENDING = /(?:^|\s)(?:sdn\.?\s*bhd\.?|s\/b|bhd\.?|berhad|plt)\.?\s*$/;
const PUNCTUATION = /[^a-z0-9&\s]/g;
const SPACES = /\s+/g;

function stripEndings(s: string): string {
  let value = s;
  for (;;) {
    const next = value.replace(LEGAL_ENDING, '').trim();
    if (next === value) return value;
    value = next;
  }
}

function fold(s: string): string {
  let out = '';
  for (const ch of s) out += ACCENTS[ch] ?? ch;
  return out;
}

/** BR-KEY-01: the key of an already cleaned name. Null or blank gives ''. */
export function counterpartyKey(cleanedName: string | null | undefined): string {
  if (cleanedName === null || cleanedName === undefined) return '';
  let s = fold(cleanedName.toLowerCase());
  const cut = BRANCH.exec(s);
  if (cut) s = s.substring(0, cut.index);
  s = stripEndings(s.trim());
  s = s.replace(PUNCTUATION, ' ').replace(SPACES, ' ').trim();
  s = stripEndings(s);
  return s.replace(SPACES, ' ').trim();
}

/** BR-KEY-02: the first check that applies decides. */
export function classify(args: {
  rawName: string | null;
  kind: RuleKind;
  override?: 'business' | 'person' | null;
}): CounterpartyClass {
  if (args.override) return args.override;
  if (args.kind === 'business') return 'business';
  if (args.kind === 'person') return 'person';
  // ADR 0017: a "paid … to" merchant payment is a business unless the name is a person's.
  if (args.kind === 'merchantPayment') return PERSON_RE.test(args.rawName ?? '') ? 'person' : 'business';
  const name = args.rawName ?? '';
  if (name.trim() === '') return 'unknown';
  if (BUSINESS_RE.test(name)) return 'business';
  if (PERSON_RE.test(name)) return 'person';
  return 'unknown';
}

const TOP_UP = /\b(?:re-?load(?:ed|ing)?|top(?:ped)?[ -]?up)\b/i;

export function looksLikeTopUp(text: string | null): boolean {
  return text !== null && TOP_UP.test(text);
}

/** BR-OWN-01. */
export function isOwnTransfer(text: string | null, key: string, myAccountKeys: ReadonlySet<string>): boolean {
  return looksLikeTopUp(text) || (key.length > 0 && myAccountKeys.has(key));
}
