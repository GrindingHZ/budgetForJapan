import { toSen } from '../../common/money/money.rules';

/**
 * The one formatter for insight values (TR-AI-13): the facts screen, the AI request and the
 * summary validator all use these exact strings. "RM 1,234.50", "24%", "November 2026".
 */

export const MONTH_NAMES = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
] as const;

function groupThousands(digits: string): string {
  return digits.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}

/** 123450n → "RM 1,234.50"; negative → "-RM 1,234.50". */
export function formatMoneySen(sen: bigint): string {
  const neg = sen < 0n;
  const abs = neg ? -sen : sen;
  const whole = groupThousands((abs / 100n).toString());
  const frac = (abs % 100n).toString().padStart(2, '0');
  return `${neg ? '-' : ''}RM ${whole}.${frac}`;
}

/** "1234.5" (any numeric column form) → "RM 1,234.50". */
export function formatMoney(value: string): string {
  return formatMoneySen(toSen(value));
}

/** 24 → "24%". */
export function formatPct(pct: number): string {
  return `${pct}%`;
}

/** 1234 → "1,234". */
export function formatCount(n: number): string {
  return `${n < 0 ? '-' : ''}${groupThousands(Math.abs(n).toString())}`;
}

/** "2026-11" → "November 2026" (MYT month). */
export function monthLabel(month: string): string {
  const m = /^(\d{4})-(0[1-9]|1[0-2])$/.exec(month);
  if (!m) throw new Error(`Invalid month: ${month}`);
  return `${MONTH_NAMES[Number(m[2]) - 1]} ${m[1]}`;
}

/** part / whole as a whole percent, rounded half away from zero, exact (bigint). */
export function roundPct(part: bigint, whole: bigint): number {
  if (whole === 0n) throw new Error('roundPct: whole is 0');
  const neg = part < 0n !== whole < 0n && part !== 0n;
  const p = part < 0n ? -part : part;
  const w = whole < 0n ? -whole : whole;
  const rounded = (p * 200n + w) / (2n * w);
  return Number(neg ? -rounded : rounded);
}

/** pct% of an amount in sen, rounded half up to the sen (targets, BR-BUD-07). */
export function pctOfSen(sen: bigint, pct: number): bigint {
  return (sen * BigInt(pct) + 50n) / 100n;
}

/** sum / k rounded half up to the sen (averages). */
export function averageSen(sum: bigint, k: number): bigint {
  const kk = BigInt(k);
  return (sum * 2n + kk) / (2n * kk);
}
