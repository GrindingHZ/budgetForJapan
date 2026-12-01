/**
 * Money as integer sen (BRIEF: exact decimals, never floats). Strings on the wire and in the
 * database have exactly 2 decimals ("12.50").
 */

export type Sen = number;

export function toMoney(sen: Sen): string {
  if (!Number.isSafeInteger(sen) || sen <= 0) throw new Error(`bad amount ${sen} sen`);
  const ringgit = Math.floor(sen / 100);
  const cents = sen % 100;
  return `${ringgit}.${cents.toString().padStart(2, '0')}`;
}

export function parseMoney(text: string): Sen {
  const m = /^(\d+)\.(\d{2})$/.exec(text);
  if (!m) throw new Error(`bad money "${text}"`);
  return Number(m[1]) * 100 + Number(m[2]);
}

/** "1,284.10" style, for display in summaries. */
export function formatGrouped(sen: Sen): string {
  const [whole, frac] = toMoney(sen).split('.') as [string, string];
  return `${whole.replace(/\B(?=(\d{3})+$)/g, ',')}.${frac}`;
}
