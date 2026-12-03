import { toSen } from '../../common/money/money.rules';
import { addMonths, mytMonthOf, mytWeekday } from '../../common/time/time.rules';
import type { Bucket, CategoryType } from '../categories/categories.rules';
import type { CounterpartyClass } from '../payments/payments.rules';
import {
  averageSen,
  formatCount,
  formatMoneySen,
  formatPct,
  monthLabel,
  pctOfSen,
  roundPct,
} from './format.rules';

/**
 * Monthly insight facts F01–F11 (spec 9.1). Pure: the caller passes the counted payments
 * (saved, not deleted, not own transfers, BR-BUD-02) of the month and the 3 months before.
 */

/** Appendix A insight thresholds. */
export const CATEGORY_CHANGE_PCT = 25;
export const CATEGORY_CHANGE_MIN_SEN = 5_000n; // RM 50
export const INCOME_CHANGE_PCT = 15;
export const FREQUENT_MIN_COUNT = 8;
export const FREQUENT_MAX_SEN = 3_000n; // each under RM 30
export const RECURRING_TOLERANCE_PCT = 5;
export const RECURRING_MONTHS = 3;
export const AVERAGE_MONTHS = 3;
export const AVERAGE_MIN_MONTHS = 2;
export const CLOSE_TO_LIMIT_PCT = 80;
export const TOP_COUNTERPARTIES = 3;
export const MAX_CATEGORY_CHANGES = 3;
export const MAX_RECURRING = 3;

/** Template order (BR-INS-04): F01, F03, F02, … */
export const FACT_PRIORITY: Record<FactId, number> = {
  F01: 1,
  F03: 2,
  F02: 3,
  F11: 4,
  F04: 5,
  F06: 6,
  F05: 7,
  F08: 8,
  F10: 9,
  F07: 10,
  F09: 11,
};

export type FactId =
  'F01' | 'F02' | 'F03' | 'F04' | 'F05' | 'F06' | 'F07' | 'F08' | 'F09' | 'F10' | 'F11';

export interface FactPayment {
  amount: string;
  type: CategoryType;
  categoryId: string | null;
  counterpartyKey: string;
  counterpartyName: string;
  counterpartyClass: CounterpartyClass;
  paidAt: Date;
}

export interface FactCategory {
  id: string;
  name: string;
  type: CategoryType;
  bucket: Bucket | null;
  countsAsIncome: boolean;
}

export interface PlanTargetsPct {
  needs: number;
  wants: number;
  savings: number;
}

export const DEFAULT_TARGETS: PlanTargetsPct = { needs: 50, wants: 30, savings: 20 };

export interface GroupRank {
  groupId: string;
  groupName: string;
  /** null = not ranked this month (BR-LB-04). */
  rank: number | null;
  memberCount: number;
}

export interface FactsInput {
  /** YYYY-MM (MYT) being summarised. */
  month: string;
  /** Counted payments of `month` and the 3 months before it. */
  payments: FactPayment[];
  categories: FactCategory[];
  targets: PlanTargetsPct;
  ranks: GroupRank[];
}

/**
 * One fact line (TR-AI-13). `display` holds every value exactly as shown; `names` the
 * category, business, group and month names the summary may use (validator only).
 */
export interface Fact {
  id: FactId;
  priority: number;
  text: string;
  display: string[];
  names: string[];
}

export interface MonthTotals {
  /** Counted payments of the month, any type. */
  count: number;
  income: bigint;
  needs: bigint;
  wants: bigint;
  savingsMoved: bigint;
  uncategorizedSpent: bigint;
  /** BR-BUD-06: Needs + Wants + Uncategorized Spent. */
  spending: bigint;
  /** Income − Spending; can be negative. */
  leftover: bigint;
  /** Spent per category id (categorised only). */
  byCategory: Map<string, bigint>;
}

const sen = (p: FactPayment) => toSen(p.amount);

/** The category a payment counts in, or null (uncategorized, unknown or of the other type). */
function categoryOf(p: FactPayment, cats: Map<string, FactCategory>): FactCategory | null {
  if (p.categoryId === null) return null;
  const c = cats.get(p.categoryId);
  return c && c.type === p.type ? c : null;
}

/** Spending payments: Spent and not in a Savings-bucket category (BR-BUD-05/06). */
function isSpending(p: FactPayment, cats: Map<string, FactCategory>): boolean {
  if (p.type !== 'spent') return false;
  return categoryOf(p, cats)?.bucket !== 'savings';
}

/** 50/30/20 totals of one month (BR-BUD-03..06). */
export function monthTotals(payments: FactPayment[], cats: Map<string, FactCategory>): MonthTotals {
  const t: MonthTotals = {
    count: payments.length,
    income: 0n,
    needs: 0n,
    wants: 0n,
    savingsMoved: 0n,
    uncategorizedSpent: 0n,
    spending: 0n,
    leftover: 0n,
    byCategory: new Map(),
  };
  for (const p of payments) {
    const c = categoryOf(p, cats);
    const amount = sen(p);
    if (p.type === 'received') {
      if (c?.countsAsIncome) t.income += amount;
      continue;
    }
    if (!c) t.uncategorizedSpent += amount;
    else {
      t.byCategory.set(c.id, (t.byCategory.get(c.id) ?? 0n) + amount);
      if (c.bucket === 'needs') t.needs += amount;
      else if (c.bucket === 'wants') t.wants += amount;
      else if (c.bucket === 'savings') t.savingsMoved += amount;
    }
  }
  t.spending = t.needs + t.wants + t.uncategorizedSpent;
  t.leftover = t.income - t.spending;
  return t;
}

export type BucketStatus = 'on track' | 'close to limit' | 'over';

/** BR-BUD-08 for Needs and Wants: < 80% on track, 80–99% close to limit, ≥ 100% over. */
export function bucketStatus(actual: bigint, target: bigint): BucketStatus {
  if (target <= 0n) return actual > 0n ? 'over' : 'on track';
  if (actual * 100n >= target * 100n) return 'over';
  if (actual * 100n >= target * BigInt(CLOSE_TO_LIMIT_PCT)) return 'close to limit';
  return 'on track';
}

function plural(n: number, one: string, many: string): string {
  return `${formatCount(n)} ${n === 1 ? one : many}`;
}

function uniq(values: string[]): string[] {
  return [...new Set(values)];
}

interface Context {
  input: FactsInput;
  cats: Map<string, FactCategory>;
  label: string;
  current: FactPayment[];
  totals: MonthTotals;
  /** Months (of the 3 before) with at least one counted payment, newest first. */
  averageMonths: string[];
  totalsOf: (month: string) => MonthTotals;
  paymentsOf: (month: string) => FactPayment[];
}

function fact(
  ctx: Context,
  id: FactId,
  text: string,
  display: string[],
  names: string[] = [],
): Fact {
  return {
    id,
    priority: FACT_PRIORITY[id],
    text,
    display: uniq(display),
    names: uniq([ctx.label, ...names]),
  };
}

/** F01 bucket_status (Income > 0). */
function f01(ctx: Context): Fact | null {
  const { totals: t, input } = ctx;
  if (t.income <= 0n) return null;
  const parts: string[] = [];
  const display: string[] = [];
  for (const [bucket, label] of [
    ['needs', 'Needs'],
    ['wants', 'Wants'],
  ] as const) {
    const actual = t[bucket];
    const target = pctOfSen(t.income, input.targets[bucket]);
    const status = bucketStatus(actual, target);
    if (target > 0n) {
      const used = formatPct(roundPct(actual, target));
      parts.push(
        `${label}: ${formatMoneySen(actual)} of the ${formatMoneySen(target)} target (${used}, ${status})`,
      );
      display.push(formatMoneySen(actual), formatMoneySen(target), used);
    } else {
      parts.push(`${label}: ${formatMoneySen(actual)} with no target set (${status})`);
      display.push(formatMoneySen(actual));
    }
  }
  const savingsTarget = pctOfSen(t.income, input.targets.savings);
  const leftover =
    t.leftover < 0n ? `over by ${formatMoneySen(-t.leftover)}` : formatMoneySen(t.leftover);
  display.push(t.leftover < 0n ? formatMoneySen(-t.leftover) : formatMoneySen(t.leftover));
  display.push(formatMoneySen(savingsTarget));
  if (t.leftover >= savingsTarget) {
    parts.push(
      `Savings (leftover): ${leftover} against the ${formatMoneySen(savingsTarget)} target (on track)`,
    );
  } else {
    const short = formatMoneySen(savingsTarget - t.leftover);
    parts.push(
      `Savings (leftover): ${leftover} against the ${formatMoneySen(savingsTarget)} target (short by ${short})`,
    );
    display.push(short);
  }
  if (t.savingsMoved > 0n) {
    parts.push(`moved to savings: ${formatMoneySen(t.savingsMoved)}`);
    display.push(formatMoneySen(t.savingsMoved));
  }
  return fact(ctx, 'F01', parts.join('; '), display);
}

/** F02 savings_rate (Income > 0 this month and last month). */
function f02(ctx: Context): Fact | null {
  const prevMonth = addMonths(ctx.input.month, -1);
  const prev = ctx.totalsOf(prevMonth);
  const t = ctx.totals;
  if (t.income <= 0n || prev.income <= 0n) return null;
  const now = formatPct(roundPct(t.leftover, t.income));
  const before = formatPct(roundPct(prev.leftover, prev.income));
  const prevLabel = monthLabel(prevMonth);
  return fact(
    ctx,
    'F02',
    `Savings rate (leftover as a share of income) was ${now} in ${ctx.label}, compared with ${before} in ${prevLabel}`,
    [now, before],
    [prevLabel],
  );
}

/** The average months exist (spec 9.1: at least 2 of the 3 months before). */
function hasAverage(ctx: Context): boolean {
  return ctx.averageMonths.length >= AVERAGE_MIN_MONTHS;
}

/** F03 category_change (average exists). */
function f03(ctx: Context): Fact | null {
  if (!hasAverage(ctx)) return null;
  const k = ctx.averageMonths.length;
  const kk = BigInt(k);
  const ids = new Set<string>(ctx.totals.byCategory.keys());
  const past = ctx.averageMonths.map((m) => ctx.totalsOf(m));
  for (const p of past) for (const id of p.byCategory.keys()) ids.add(id);
  const changes: {
    name: string;
    up: boolean;
    now: bigint;
    avg: bigint;
    pct: number;
    diff: bigint;
  }[] = [];
  for (const id of ids) {
    const cat = ctx.cats.get(id);
    // Savings-bucket categories are not spending; F01 reports what was moved to savings.
    if (!cat || cat.type !== 'spent' || cat.bucket === 'savings') continue;
    const now = ctx.totals.byCategory.get(id) ?? 0n;
    const sum = past.reduce((s, p) => s + (p.byCategory.get(id) ?? 0n), 0n);
    // A category with no history has no average to compare with.
    if (sum === 0n) continue;
    const diffK = now * kk - sum; // (this − average) × k, exact
    const absK = diffK < 0n ? -diffK : diffK;
    const bigEnough =
      absK * 100n >= sum * BigInt(CATEGORY_CHANGE_PCT) && absK >= CATEGORY_CHANGE_MIN_SEN * kk;
    if (!bigEnough || diffK === 0n) continue;
    changes.push({
      name: cat.name,
      up: diffK > 0n,
      now,
      avg: averageSen(sum, k),
      pct: roundPct(absK, sum),
      diff: absK,
    });
  }
  if (changes.length === 0) return null;
  changes.sort((a, b) =>
    b.diff > a.diff ? 1 : b.diff < a.diff ? -1 : a.name.localeCompare(b.name),
  );
  const top = changes.slice(0, MAX_CATEGORY_CHANGES);
  const display: string[] = [];
  const text = top
    .map((c) => {
      const pct = formatPct(c.pct);
      display.push(formatMoneySen(c.now), formatMoneySen(c.avg), pct);
      return `${c.name} is ${c.up ? 'up' : 'down'} from the average of recent months: ${formatMoneySen(c.now)} against ${formatMoneySen(c.avg)} (${pct} ${c.up ? 'more' : 'less'})`;
    })
    .join('; ');
  return fact(
    ctx,
    'F03',
    text,
    display,
    top.map((c) => c.name),
  );
}

interface CounterpartyTotal {
  key: string;
  name: string;
  total: bigint;
  count: number;
  allSmall: boolean;
  lastAt: number;
}

/**
 * Spending per business counterparty key (names: latest seen). Money moved to a Savings-bucket
 * category is not spending (BR-BUD-06), so a monthly ASNB transfer is never a "top shop".
 */
function businessSpent(
  payments: FactPayment[],
  cats: Map<string, FactCategory>,
): Map<string, CounterpartyTotal> {
  const out = new Map<string, CounterpartyTotal>();
  for (const p of payments) {
    if (!isSpending(p, cats) || p.counterpartyClass !== 'business') continue;
    const amount = sen(p);
    const row = out.get(p.counterpartyKey) ?? {
      key: p.counterpartyKey,
      name: p.counterpartyName,
      total: 0n,
      count: 0,
      allSmall: true,
      lastAt: -Infinity,
    };
    row.total += amount;
    row.count += 1;
    row.allSmall = row.allSmall && amount < FREQUENT_MAX_SEN;
    if (p.paidAt.getTime() > row.lastAt) {
      row.lastAt = p.paidAt.getTime();
      row.name = p.counterpartyName;
    }
    out.set(p.counterpartyKey, row);
  }
  return out;
}

const byTotalDesc = (a: CounterpartyTotal, b: CounterpartyTotal) =>
  a.total !== b.total
    ? b.total > a.total
      ? 1
      : -1
    : b.count - a.count || a.name.localeCompare(b.name);

/** F04 top_counterparties: businesses only; persons are left out (TC-INS-02). */
function f04(ctx: Context): Fact | null {
  const rows = [...businessSpent(ctx.current, ctx.cats).values()]
    .sort(byTotalDesc)
    .slice(0, TOP_COUNTERPARTIES);
  if (rows.length === 0) return null;
  const display: string[] = [];
  const text = rows
    .map((r) => {
      display.push(formatMoneySen(r.total), formatCount(r.count));
      return `${r.name} ${formatMoneySen(r.total)} (${plural(r.count, 'payment', 'payments')})`;
    })
    .join('; ');
  return fact(
    ctx,
    'F04',
    `Top shops by spending: ${text}`,
    display,
    rows.map((r) => r.name),
  );
}

/**
 * F05 frequent_small: ≥ 8 Spent payments in the month to one counterparty, each under RM 30.
 * Only businesses are named in facts (BR-INS-02), so person counterparties are left out.
 */
function f05(ctx: Context): Fact | null {
  const rows = [...businessSpent(ctx.current, ctx.cats).values()]
    .filter((r) => r.count >= FREQUENT_MIN_COUNT && r.allSmall)
    .sort((a, b) => b.count - a.count || byTotalDesc(a, b));
  const r = rows[0];
  if (!r) return null;
  const limit = formatMoneySen(FREQUENT_MAX_SEN);
  return fact(
    ctx,
    'F05',
    `${r.name} had ${plural(r.count, 'small payment', 'small payments')}, each under ${limit}, totalling ${formatMoneySen(r.total)}`,
    [formatCount(r.count), limit, formatMoneySen(r.total)],
    [r.name],
  );
}

/**
 * F06 recurring: the same business key with Spent in each of the last 3 months (this month
 * and the 2 before), each month's amount within ±5% of this month's.
 */
function f06(ctx: Context): Fact | null {
  const months = Array.from({ length: RECURRING_MONTHS }, (_, i) => addMonths(ctx.input.month, -i));
  const perMonth = months.map((m) => businessSpent(ctx.paymentsOf(m), ctx.cats));
  const rows: CounterpartyTotal[] = [];
  for (const row of perMonth[0].values()) {
    const ok = perMonth.slice(1).every((pm) => {
      const other = pm.get(row.key);
      if (!other) return false;
      const diff = other.total - row.total;
      const abs = diff < 0n ? -diff : diff;
      return abs * 100n <= row.total * BigInt(RECURRING_TOLERANCE_PCT);
    });
    if (ok) rows.push(row);
  }
  if (rows.length === 0) return null;
  const top = rows.sort(byTotalDesc).slice(0, MAX_RECURRING);
  return fact(
    ctx,
    'F06',
    `Probable subscriptions or bills, about the same amount in each of the last three months: ${top
      .map((r) => `${r.name} ${formatMoneySen(r.total)}`)
      .join('; ')}`,
    top.map((r) => formatMoneySen(r.total)),
    top.map((r) => r.name),
  );
}

/** F07 weekend_share (Spending > 0): Saturday and Sunday in MYT. */
function f07(ctx: Context): Fact | null {
  if (ctx.totals.spending <= 0n) return null;
  let weekend = 0n;
  for (const p of ctx.current) {
    if (!isSpending(p, ctx.cats)) continue;
    const day = mytWeekday(p.paidAt);
    if (day === 0 || day === 6) weekend += sen(p);
  }
  const pct = formatPct(roundPct(weekend, ctx.totals.spending));
  return fact(
    ctx,
    'F07',
    `${pct} of spending (${formatMoneySen(weekend)}) was on Saturdays and Sundays`,
    [pct, formatMoneySen(weekend)],
  );
}

/** F08 largest_payment (Spending > 0): counterparty named only for a business. */
function f08(ctx: Context): Fact | null {
  if (ctx.totals.spending <= 0n) return null;
  let best: FactPayment | null = null;
  for (const p of ctx.current) {
    if (!isSpending(p, ctx.cats)) continue;
    if (
      best === null ||
      sen(p) > sen(best) ||
      (sen(p) === sen(best) && p.paidAt.getTime() > best.paidAt.getTime())
    ) {
      best = p;
    }
  }
  if (!best) return null;
  const cat = categoryOf(best, ctx.cats);
  const catName = cat?.name ?? 'Uncategorized';
  const amount = formatMoneySen(sen(best));
  const isBusiness = best.counterpartyClass === 'business';
  const text = isBusiness
    ? `The largest payment was ${amount} at ${best.counterpartyName} (${catName})`
    : `The largest payment was ${amount} (${catName})`;
  return fact(
    ctx,
    'F08',
    text,
    [amount],
    isBusiness ? [best.counterpartyName, catName] : [catName],
  );
}

/** F09 uncategorized (count > 0): Spent and Received payments with no category. */
function f09(ctx: Context): Fact | null {
  const rows = ctx.current.filter((p) => categoryOf(p, ctx.cats) === null);
  if (rows.length === 0) return null;
  const total = rows.reduce((s, p) => s + sen(p), 0n);
  const n = rows.length;
  return fact(
    ctx,
    'F09',
    `${plural(n, 'payment has', 'payments have')} no category yet, totalling ${formatMoneySen(total)}`,
    [formatCount(n), formatMoneySen(total)],
  );
}

/** F10 leaderboard: final rank in each group, Total tab (in ≥ 1 group and ranked). */
function f10(ctx: Context): Fact | null {
  const ranked = ctx.input.ranks
    .filter((r): r is GroupRank & { rank: number } => r.rank !== null && r.rank >= 1)
    .sort((a, b) => a.rank - b.rank || a.groupName.localeCompare(b.groupName));
  if (ranked.length === 0) return null;
  const display: string[] = [];
  const text = ranked
    .map((r) => {
      display.push(formatCount(r.rank), formatCount(r.memberCount));
      return `rank ${formatCount(r.rank)} of ${formatCount(r.memberCount)} in ${r.groupName}`;
    })
    .join('; ');
  return fact(
    ctx,
    'F10',
    `Group leaderboard (Total): ${text}`,
    display,
    ranked.map((r) => r.groupName),
  );
}

/** F11 income_change: income vs average, ≥ ±15% (average exists). */
function f11(ctx: Context): Fact | null {
  if (!hasAverage(ctx)) return null;
  const k = ctx.averageMonths.length;
  const sum = ctx.averageMonths.reduce((s, m) => s + ctx.totalsOf(m).income, 0n);
  if (sum === 0n) return null;
  const diffK = ctx.totals.income * BigInt(k) - sum;
  const absK = diffK < 0n ? -diffK : diffK;
  if (diffK === 0n || absK * 100n < sum * BigInt(INCOME_CHANGE_PCT)) return null;
  const up = diffK > 0n;
  const now = formatMoneySen(ctx.totals.income);
  const avg = formatMoneySen(averageSen(sum, k));
  const pct = formatPct(roundPct(absK, sum));
  return fact(
    ctx,
    'F11',
    `Income is ${up ? 'up' : 'down'} from the average of recent months: ${now} against ${avg} (${pct} ${up ? 'more' : 'less'})`,
    [now, avg, pct],
  );
}

const BUILDERS: ((ctx: Context) => Fact | null)[] = [
  f01,
  f02,
  f03,
  f04,
  f05,
  f06,
  f07,
  f08,
  f09,
  f10,
  f11,
];

/** Every fact that applies to the month, ordered by priority (spec 9.1). */
export function buildFacts(input: FactsInput): Fact[] {
  const cats = new Map(input.categories.map((c) => [c.id, c]));
  const byMonth = new Map<string, FactPayment[]>();
  for (const p of input.payments) {
    const m = mytMonthOf(p.paidAt);
    byMonth.set(m, [...(byMonth.get(m) ?? []), p]);
  }
  const totalsCache = new Map<string, MonthTotals>();
  const paymentsOf = (m: string) => byMonth.get(m) ?? [];
  const totalsOf = (m: string) => {
    let t = totalsCache.get(m);
    if (!t) {
      t = monthTotals(paymentsOf(m), cats);
      totalsCache.set(m, t);
    }
    return t;
  };
  const averageMonths = Array.from({ length: AVERAGE_MONTHS }, (_, i) =>
    addMonths(input.month, -(i + 1)),
  ).filter((m) => paymentsOf(m).length > 0);
  const ctx: Context = {
    input,
    cats,
    label: monthLabel(input.month),
    current: paymentsOf(input.month),
    totals: totalsOf(input.month),
    averageMonths,
    totalsOf,
    paymentsOf,
  };
  return BUILDERS.map((b) => b(ctx))
    .filter((f): f is Fact => f !== null)
    .sort((a, b) => a.priority - b.priority);
}

/** First month whose payments the facts need (the 3 months before the summarised one). */
export function factsWindowStart(month: string): string {
  return addMonths(month, -AVERAGE_MONTHS);
}
