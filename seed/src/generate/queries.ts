import { evaluateCrowd, atLeastPct, type CrowdResult } from '../rules/crowd.js';
import { parseMoney, type Sen } from '../rules/money.js';
import { addMonths, DAY_MS, mytTime, type MonthRef } from '../rules/time.js';
import type { CategoryRow, PaymentRow, Tables } from './model.js';

/**
 * Read-only queries over seeded rows that mirror the server and phone rules, used by the
 * generator's own checks, the summary and the tests: leaderboard (spec 13.7, BR-LB-02..04),
 * memory (BR-MEM-01/02), crowd (BR-CRD-02), plan income (BR-BUD-03).
 */
export class Queries {
  readonly userId: Map<string, string>;
  private readonly cats = new Map<string, CategoryRow>();

  constructor(readonly t: Tables, readonly nowMs: number) {
    this.userId = new Map(t.users.map((u) => [u.username, u.id]));
    for (const c of t.categories) this.cats.set(`${c.user_id}|${c.id}`, c);
  }

  id(username: string): string {
    const id = this.userId.get(username);
    if (!id) throw new Error(`unknown user ${username}`);
    return id;
  }

  category(p: PaymentRow): CategoryRow | null {
    return p.category_id === null ? null : this.cats.get(`${p.user_id}|${p.category_id}`) ?? null;
  }

  paymentsOf(username: string): PaymentRow[] {
    const id = this.id(username);
    return this.t.payments.filter((p) => p.user_id === id && p.deleted_at === null);
  }

  inMonth(p: PaymentRow, m: MonthRef): boolean {
    const t = Date.parse(p.paid_at);
    return t >= mytTime(m, 1) && t < mytTime(addMonths(m, 1), 1);
  }

  /** BR-LB-02 total for a user and month; `tab` = canonical id or undefined for Total. */
  leaderboardTotal(username: string, m: MonthRef, opts: { tab?: string; hide?: Set<string> } = {}): Sen {
    let total = 0;
    for (const p of this.paymentsOf(username)) {
      if (!this.inMonth(p, m) || p.type !== 'spent' || p.own_transfer || p.hidden_from_leaderboards) continue;
      if (opts.hide?.has(p.id)) continue;
      const c = this.category(p);
      if ((c?.bucket ?? 'none') === 'savings') continue;
      if (opts.tab !== undefined) {
        const canonical = c === null ? 'uncategorized' : c.is_default ? c.id : c.canonical_id;
        if (canonical !== opts.tab) continue;
      }
      total += parseMoney(p.amount);
    }
    return total;
  }

  /** BR-LB-04: ranked when the member has any saved payment in the month. */
  isRanked(username: string, m: MonthRef): boolean {
    return this.paymentsOf(username).some((p) => this.inMonth(p, m));
  }

  groupMembers(groupName: string): string[] {
    const g = this.t.groups.find((x) => x.name === groupName);
    if (!g) throw new Error(`unknown group ${groupName}`);
    const ids = new Set(this.t.group_members.filter((m) => m.group_id === g.id).map((m) => m.user_id));
    return this.t.users.filter((u) => ids.has(u.id)).map((u) => u.username);
  }

  /** BR-LB-03: lowest first; equal totals share a rank (1, 1, 3); ties by display name. */
  leaderboard(groupName: string, m: MonthRef, opts: { tab?: string; hide?: Set<string> } = {}): {
    ranked: { username: string; displayName: string; total: Sen; rank: number }[];
    unranked: string[];
  } {
    const members = this.groupMembers(groupName);
    const display = new Map(this.t.users.map((u) => [u.username, u.display_name]));
    const ranked = members
      .filter((u) => this.isRanked(u, m))
      .map((u) => ({ username: u, displayName: display.get(u) ?? u, total: this.leaderboardTotal(u, m, opts), rank: 0 }))
      .sort((a, b) => a.total - b.total || a.displayName.localeCompare(b.displayName));
    ranked.forEach((r, i) => {
      const prev = ranked[i - 1];
      r.rank = prev !== undefined && prev.total === r.total ? prev.rank : i + 1;
    });
    return { ranked, unranked: members.filter((u) => !this.isRanked(u, m)) };
  }

  /** BR-MEM-01/02 for one key + type: n and the shares per category id. */
  memory(username: string, key: string, type: 'spent' | 'received'): { n: number; shares: Map<string, number>; picked: string | null } {
    const since = this.nowMs - 90 * DAY_MS;
    const rows = this.paymentsOf(username).filter((p) =>
      p.counterparty_key === key && p.type === type && !p.own_transfer && p.category_id !== null && Date.parse(p.paid_at) >= since && Date.parse(p.paid_at) <= this.nowMs);
    const counts = new Map<string, number>();
    for (const p of rows) counts.set(p.category_id as string, (counts.get(p.category_id as string) ?? 0) + 1);
    const n = rows.length;
    let picked: string | null = null;
    if (n >= 3) {
      for (const [c, k] of counts) if (atLeastPct(k, n, 70)) picked = c;
    }
    return { n, shares: counts, picked };
  }

  crowd(key: string, type: 'spent' | 'received'): CrowdResult {
    return evaluateCrowd(
      this.t.crowd_directory
        .filter((d) => d.counterparty_key === key && d.type === type)
        .map((d) => ({ canonicalId: d.canonical_id, votes: d.votes })),
    );
  }

  /** BR-BUD-03: counted Received payments in categories that count as income. */
  income(username: string, m: MonthRef): Sen {
    let total = 0;
    for (const p of this.paymentsOf(username)) {
      if (!this.inMonth(p, m) || p.type !== 'received' || p.own_transfer) continue;
      if (this.category(p)?.counts_as_income) total += parseMoney(p.amount);
    }
    return total;
  }

  /** BR-BUD-04 for one bucket. */
  bucketTotal(username: string, m: MonthRef, bucket: 'needs' | 'wants' | 'savings'): Sen {
    let total = 0;
    for (const p of this.paymentsOf(username)) {
      if (!this.inMonth(p, m) || p.type !== 'spent' || p.own_transfer) continue;
      if (this.category(p)?.bucket === bucket) total += parseMoney(p.amount);
    }
    return total;
  }
}
