/**
 * Exact money helpers (TR-API-01). Amounts travel as strings with exactly 2 decimals and are
 * computed as integer sen (bigint). Never floats.
 */

/** numeric(14,2): up to 12 integer digits. */
const MONEY_PATTERN = /^(0|[1-9]\d{0,11})\.\d{2}$/;

export function isMoneyString(value: unknown): value is string {
  return typeof value === 'string' && MONEY_PATTERN.test(value);
}

/** Strictly positive, exactly 2 decimals (TR-SYN-12). */
export function isPositiveMoney(value: unknown): value is string {
  return isMoneyString(value) && toSen(value) > 0n;
}

/** "12.50" -> 1250n. Accepts the forms Postgres returns ("12.5", "12", "-3.10"). */
export function toSen(value: string): bigint {
  const m = /^(-)?(\d+)(?:\.(\d{1,2}))?$/.exec(value.trim());
  if (!m) throw new Error(`Not a money value: ${value}`);
  const [, neg, whole, frac = ''] = m;
  const sen = BigInt(whole) * 100n + BigInt(frac.padEnd(2, '0'));
  return neg ? -sen : sen;
}

/** 1250n -> "12.50". */
export function fromSen(sen: bigint): string {
  const neg = sen < 0n;
  const abs = neg ? -sen : sen;
  const whole = abs / 100n;
  const frac = (abs % 100n).toString().padStart(2, '0');
  return `${neg ? '-' : ''}${whole.toString()}.${frac}`;
}

/** Normalises a numeric column value to the 2-decimal wire format. */
export function normalizeMoney(value: string | number): string {
  if (typeof value === 'number') {
    if (!Number.isInteger(value)) throw new Error('Money must not be a float');
    return fromSen(BigInt(value) * 100n);
  }
  return fromSen(toSen(value));
}

export function addMoney(...values: string[]): string {
  return fromSen(values.reduce((acc, v) => acc + toSen(v), 0n));
}

export function subtractMoney(a: string, b: string): string {
  return fromSen(toSen(a) - toSen(b));
}

export function compareMoney(a: string, b: string): -1 | 0 | 1 {
  const d = toSen(a) - toSen(b);
  return d === 0n ? 0 : d < 0n ? -1 : 1;
}
