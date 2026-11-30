/** Group leaderboard rules (section 8, BR-LB-01..08). Pure: no Nest, no TypeORM. */
import { compareMoney, normalizeMoney } from '../../common/money/money.rules';
import { getDefaultCategory, LEADERBOARD_CATEGORY_TABS } from '../categories/categories.rules';

export const TOTAL_TAB = 'total';

/** BR-LB-05: Total, then one tab per default Spent category except Savings. */
export const LEADERBOARD_TABS: readonly string[] = [TOTAL_TAB, ...LEADERBOARD_CATEGORY_TABS];

/** Short tab labels as listed in BR-LB-05. */
const TAB_LABELS: Record<string, string> = {
  total: 'Total',
  food: 'Food',
  groceries: 'Groceries',
  transport: 'Transport',
  bills: 'Bills',
  housing: 'Housing',
  health: 'Health',
  shopping: 'Shopping',
  entertainment: 'Entertainment',
  transfer_out: 'Transfer to people',
  other: 'Other',
};

export interface LeaderboardTab {
  id: string;
  name: string;
  colorHex: string | null;
}

export function isLeaderboardTab(tab: string): boolean {
  return LEADERBOARD_TABS.includes(tab);
}

export function leaderboardTabs(): LeaderboardTab[] {
  return LEADERBOARD_TABS.map((id) => ({
    id,
    name: TAB_LABELS[id] ?? getDefaultCategory(id)?.name ?? id,
    colorHex: getDefaultCategory(id)?.colorHex ?? null,
  }));
}

export interface MemberTotal {
  userId: string;
  username: string | null;
  displayName: string;
  /** BR-LB-04: at least one saved payment of any kind in the month. */
  ranked: boolean;
  /** Sum for the tab, 2-decimal string. */
  total: string;
}

export interface RankedEntry extends MemberTotal {
  /** 1-based; equal totals share a rank and the next rank skips (1, 1, 3). Null = unranked. */
  rank: number | null;
}

function byName(a: MemberTotal, b: MemberTotal): number {
  return (
    a.displayName.localeCompare(b.displayName, 'en', { sensitivity: 'base' }) ||
    a.displayName.localeCompare(b.displayName) ||
    a.userId.localeCompare(b.userId)
  );
}

/**
 * BR-LB-03/04: lowest total first; ties share a rank (1, 1, 3) and are ordered by display
 * name. Members without any payment this month follow, unranked, by display name. In a
 * category tab ranked members with RM 0 come first (BR-LB-05) because 0 is the lowest total.
 */
export function rankMembers(rows: MemberTotal[]): RankedEntry[] {
  const norm = rows.map((r) => ({ ...r, total: normalizeMoney(r.total) }));
  const ranked = norm
    .filter((r) => r.ranked)
    .sort((a, b) => compareMoney(a.total, b.total) || byName(a, b));
  const out: RankedEntry[] = [];
  ranked.forEach((r, i) => {
    const prev = out[i - 1];
    const rank =
      prev && prev.rank !== null && compareMoney(prev.total, r.total) === 0 ? prev.rank : i + 1;
    out.push({ ...r, rank });
  });
  for (const r of norm.filter((x) => !x.ranked).sort(byName)) out.push({ ...r, rank: null });
  return out;
}

/** A member's rank in a ranked list (F10 for insights); null when not ranked or absent. */
export function rankOf(entries: RankedEntry[], userId: string): number | null {
  return entries.find((e) => e.userId === userId)?.rank ?? null;
}
