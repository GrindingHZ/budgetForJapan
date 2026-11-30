import { describe, expect, it } from 'vitest';
import { CROWD_KEYS, runChecks } from '../src/generate/checks.js';
import { generate, snapshotHash, snapshotJson } from '../src/generate/index.js';
import type { PaymentRow } from '../src/generate/model.js';
import { Queries } from '../src/generate/queries.js';
import { classify, cleanName, counterpartyKey } from '../src/rules/counterparty.js';
import { computeVoterHash } from '../src/rules/crowd.js';
import { parseMoney } from '../src/rules/money.js';
import { DAY_MS, mytParts, parseInstant, type MonthRef } from '../src/rules/time.js';
import { UUID_PATTERN } from '../src/rules/uuid.js';
import { APP_PACKAGES, getTemplate, TEMPLATES } from '../src/rules/templates.js';

const g = generate();
const s = g.snapshot;
const t = s.tables;
const now = parseInstant(s.meta.now);
const q = new Queries(t, now);
const AUG: MonthRef = { year: 2026, month: 8 };
const SEP: MonthRef = { year: 2026, month: 9 };
const OCT: MonthRef = { year: 2026, month: 10 };
const NOV: MonthRef = { year: 2026, month: 11 };

describe('TR-SEED-01 determinism', () => {
  it('two runs give the identical snapshot (same hash, same photo bytes)', () => {
    const again = generate();
    expect(snapshotHash(again.snapshot)).toBe(snapshotHash(s));
    expect(snapshotJson(again.snapshot)).toBe(snapshotJson(s));
    expect(again.snapshot.photos.map((p) => p.sha256)).toEqual(s.photos.map((p) => p.sha256));
  });

  it('defaults to now = 2026-11-30 12:00 MYT with Aug (lead-in), Sep, Oct and Nov to date', () => {
    expect(s.meta.now).toBe('2026-11-30T12:00:00+08:00');
    expect(s.meta.months).toEqual(['2026-08', '2026-09', '2026-10', '2026-11']);
    expect(s.meta.seed).toBe(42);
  });

  it('a different SEED_NOW gives a different seed', () => {
    const other = generate({ now: '2026-11-29T12:00:00+08:00' });
    expect(snapshotHash(other.snapshot)).not.toBe(snapshotHash(s));
  });

  it('every built-in precondition holds', () => {
    expect(runChecks(s)).toEqual([]);
  });
});

describe('users and categories', () => {
  it('10 personas, active, consented, dev-auth friendly ids', () => {
    expect(t.users.map((u) => u.username)).toEqual([
      'aiman.k', 'meiling', 'raj.k', 'nurul.h', 'danieltan', 'siti.a', 'hafiz.r', 'weijie', 'farah.saves', 'kev.new',
    ]);
    for (const u of t.users) {
      expect(u.status).toBe('active');
      expect(u.consent_version).toBe('1');
      expect(u.clerk_user_id).toBe(`seed_${u.username}`);
      expect(u.email).toBe(`${u.username}+clerk_test@example.com`);
      expect(u.friend_code).toMatch(/^[A-HJ-NP-Z2-9]{8}$/);
      expect(u.id).toMatch(UUID_PATTERN);
      expect(u.username).toMatch(/^[a-z][a-z0-9_.]{2,19}$/);
    }
  });

  it('17 default categories per user like CategoriesService.ensureDefaults', () => {
    for (const u of t.users) {
      const defaults = t.categories.filter((c) => c.user_id === u.id && c.is_default);
      expect(defaults).toHaveLength(17);
      for (const c of defaults) {
        expect(c.canonical_id).toBe(c.id);
        expect(c.client_updated_at).toBe('1970-01-01T00:00:00.000Z');
        expect(c.device_id).toBe('server');
      }
    }
  });

  it('TC-LB-05: raj.k has "Client lunches" working like Food, and it counts in the Food tab', () => {
    const cat = t.categories.find((c) => c.user_id === q.id('raj.k') && c.name === 'Client lunches');
    expect(cat?.canonical_id).toBe('food');
    expect(cat?.id).toMatch(UUID_PATTERN);
    const food = q.leaderboardTotal('raj.k', NOV, { tab: 'food' });
    const lunches = q.paymentsOf('raj.k')
      .filter((p) => p.category_id === cat?.id && q.inMonth(p, NOV))
      .reduce((sum, p) => sum + parseMoney(p.amount), 0);
    expect(lunches).toBeGreaterThan(0);
    expect(food).toBeGreaterThanOrEqual(lunches);
  });

  it('plan targets add up to 100 and farah saves 40%', () => {
    for (const p of t.plan_targets) expect(p.needs_pct + p.wants_pct + p.savings_pct).toBe(100);
    expect(t.plan_targets.find((p) => p.user_id === q.id('farah.saves'))?.savings_pct).toBe(40);
  });
});

describe('payments', () => {
  const notification = t.payments.filter((p) => p.source === 'notification');

  it('every payment fits the database checks and the sync contract', () => {
    for (const p of t.payments) {
      expect(p.amount).toMatch(/^\d+\.\d{2}$/);
      expect(parseMoney(p.amount)).toBeGreaterThan(0);
      expect(['spent', 'received']).toContain(p.type);
      expect(['business', 'person', 'unknown']).toContain(p.counterparty_class);
      expect(['known', 'unknown']).toContain(p.capture_format);
      expect(p.id).toMatch(UUID_PATTERN);
      expect(p.version).toBe(1);
      expect(Date.parse(p.client_updated_at)).toBeGreaterThanOrEqual(Date.parse(p.paid_at));
      expect(Date.parse(p.paid_at)).toBeLessThan(now);
      if (p.own_transfer) expect(p.category_id).toBeNull();
    }
  });

  it('BR-KEY-01/02: key and class are what the phone computes from the stored name', () => {
    for (const p of t.payments) {
      expect(counterpartyKey(cleanName(p.counterparty_name))).toBe(p.counterparty_key);
    }
    for (const p of notification) {
      const tpl = Object.values(TEMPLATES).find((x) => APP_PACKAGES[x.app] === p.source_package && matches(x.text, p.raw_notification_text ?? ''));
      expect(tpl, p.raw_notification_text ?? '').toBeDefined();
      if (tpl) expect(classify({ rawName: p.counterparty_name, kind: tpl.kind })).toBe(p.counterparty_class);
    }
  });

  it('raw text comes from Appendix C templates; manual payments have none', () => {
    for (const p of t.payments) {
      if (p.source === 'manual') {
        expect(p.raw_notification_text).toBeNull();
        expect(p.dedup_key).toBe(`manual:${p.id}`);
      } else {
        expect(p.raw_notification_text).toContain(`RM`);
        expect(p.raw_notification_text).toContain(p.amount);
        expect(p.dedup_key).toMatch(/^[0-9a-f]{64}$/);
      }
    }
    expect(getTemplate('tng_reload').format).toBe('unknown');
  });

  it('dedup keys are unique per user (the phone has a UNIQUE index on dedupKey)', () => {
    const seen = new Set(t.payments.map((p) => `${p.user_id}|${p.dedup_key}`));
    expect(seen.size).toBe(t.payments.length);
  });

  it('salary on payday, rent to a landlord person, own transfers for reloads and My accounts', () => {
    const meiling = q.paymentsOf('meiling');
    const salaries = meiling.filter((p) => p.category_id === 'salary');
    expect(salaries.length).toBe(4);
    for (const p of salaries) expect(mytParts(Date.parse(p.paid_at)).day).toBe(25);
    const rent = meiling.filter((p) => p.category_id === 'housing');
    expect(rent.every((p) => p.counterparty_name === 'LIM AH KOW' && p.counterparty_class === 'person')).toBe(true);
    const aiman = q.paymentsOf('aiman.k');
    expect(aiman.some((p) => p.own_transfer && p.raw_notification_text?.includes('reloaded'))).toBe(true);
    expect(aiman.some((p) => p.own_transfer && p.counterparty_key === 'muhammad aiman bin kamal')).toBe(true);
  });

  it('no payment is in the future or after the 3-hour gap before now', () => {
    expect(Math.max(...t.payments.map((p) => Date.parse(p.paid_at)))).toBeLessThanOrEqual(now - 3 * 3600_000);
  });
});

describe('E2E preconditions (spec 17.3)', () => {
  it('E2E-01 meiling: >= 3 Jaya Grocer payments in 90 days, memory picks Groceries', () => {
    const m = q.memory('meiling', 'jaya grocer', 'spent');
    expect(m.n).toBeGreaterThanOrEqual(3);
    expect(m.picked).toBe('groceries');
    const jaya = q.paymentsOf('meiling').filter((p) => p.counterparty_key === 'jaya grocer');
    expect(jaya.every((p) => p.counterparty_class === 'business')).toBe(true);
  });

  it('E2E-02 / TR-SEED-03: crowd picks for ZUS Coffee, Jaya Grocer, Petronas and TNB (>= 5 voters, >= 70%)', () => {
    for (const { key, canonical } of CROWD_KEYS) {
      const r = q.crowd(key, 'spent');
      expect(r.voters, key).toBeGreaterThanOrEqual(5);
      expect(r.pickedCanonicalId, key).toBe(canonical);
    }
    expect(q.paymentsOf('kev.new').some((p) => p.counterparty_key === 'zus coffee')).toBe(false);
  });

  it('BR-CRD-03: votes are stored by HMAC voter hash, one per user per key + type', () => {
    const hashes = new Set(t.users.map((u) => computeVoterHash('local-dev-crowd-hash-secret-not-for-prod', u.id)));
    for (const v of t.crowd_votes) expect(hashes.has(v.voter_hash)).toBe(true);
    const keys = new Set(t.crowd_votes.map((v) => `${v.voter_hash}|${v.counterparty_key}|${v.type}`));
    expect(keys.size).toBe(t.crowd_votes.length);
    const total = t.crowd_directory.reduce((sum, d) => sum + d.votes, 0);
    expect(total).toBe(t.crowd_votes.length);
  });

  it('BR-CRD-01: only business, non-own-transfer payments with a canonical category vote', () => {
    const voteKeys = new Set(t.crowd_votes.map((v) => v.counterparty_key));
    const personKeys = new Set(t.payments.filter((p) => p.counterparty_class !== 'business').map((p) => p.counterparty_key));
    const businessKeys = new Set(t.payments.filter((p) => p.counterparty_class === 'business').map((p) => p.counterparty_key));
    for (const k of voteKeys) expect(businessKeys.has(k)).toBe(true);
    for (const k of personKeys) if (!businessKeys.has(k)) expect(voteKeys.has(k)).toBe(false);
  });

  it('E2E-03 / TR-SEED-03: "KEDAI RUNCIT AH SENG" appears nowhere', () => {
    expect(snapshotJson(s).toLowerCase()).not.toContain('ah seng');
  });

  it('E2E-04 siti.a: >= 3 transfers to HAFIZ BIN RAHMAN with mixed categories (chips, no pick)', () => {
    const m = q.memory('siti.a', 'hafiz bin rahman', 'spent');
    expect(m.n).toBeGreaterThanOrEqual(3);
    expect(m.picked).toBeNull();
    expect(m.shares.size).toBeGreaterThanOrEqual(2);
    for (const k of m.shares.values()) expect(k * 100).toBeGreaterThanOrEqual(m.n * 30);
  });

  it('hafiz.r receives from Siti as Repayment, which does not count as income', () => {
    const rec = q.paymentsOf('hafiz.r').filter((p) => p.counterparty_key === 'siti aisyah binti ahmad');
    expect(rec.length).toBeGreaterThanOrEqual(3);
    expect(rec.every((p) => p.type === 'received' && p.category_id === 'repayment' && p.counterparty_class === 'person')).toBe(true);
    const repayment = t.categories.find((c) => c.user_id === q.id('hafiz.r') && c.id === 'repayment');
    expect(repayment?.counts_as_income).toBe(false);
  });

  it('E2E-05 aiman.k: reloads are own transfers; no payments at all in November', () => {
    expect(q.paymentsOf('aiman.k').filter((p) => q.inMonth(p, NOV))).toHaveLength(0);
    const reloads = q.paymentsOf('aiman.k').filter((p) => p.raw_notification_text?.includes('reloaded'));
    expect(reloads.length).toBeGreaterThan(0);
    expect(reloads.every((p) => p.own_transfer)).toBe(true);
  });

  it('UM Gang November: aiman.k unranked, kev.new ranked (BR-LB-04, TC-LB-02)', () => {
    const lb = q.leaderboard('UM Gang', NOV);
    expect(lb.unranked).toEqual(['aiman.k']);
    expect(lb.ranked.map((r) => r.username)).toEqual(['kev.new']);
  });

  it('E2E-07 danieltan and meiling are friends and share Housemates PJ; daniel has photo posts', () => {
    const a = q.id('danieltan');
    const b = q.id('meiling');
    expect(t.friendships.some((f) => (f.user_a_id === a && f.user_b_id === b) || (f.user_a_id === b && f.user_b_id === a))).toBe(true);
    expect(q.groupMembers('Housemates PJ')).toEqual(expect.arrayContaining(['danieltan', 'meiling']));
    expect(t.posts.filter((p) => p.author_id === a && p.photo_key !== null).length).toBeGreaterThanOrEqual(3);
  });

  it('E2E-08 Office Lunch November: farah first, weijie last; hiding farah\'s largest keeps her first', () => {
    const lb = q.leaderboard('Office Lunch', NOV);
    expect(lb.unranked).toEqual([]);
    expect(lb.ranked[0]?.username).toBe('farah.saves');
    expect(lb.ranked[lb.ranked.length - 1]?.username).toBe('weijie');
    const largest = q.paymentsOf('farah.saves')
      .filter((p) => q.inMonth(p, NOV) && p.type === 'spent' && !p.own_transfer && q.category(p)?.bucket !== 'savings')
      .sort((x, y) => parseMoney(y.amount) - parseMoney(x.amount))[0] as PaymentRow;
    expect(q.leaderboard('Office Lunch', NOV, { hide: new Set([largest.id]) }).ranked[0]?.username).toBe('farah.saves');
    const weijieLargest = q.paymentsOf('weijie')
      .filter((p) => q.inMonth(p, NOV) && p.type === 'spent' && !p.own_transfer)
      .sort((x, y) => parseMoney(y.amount) - parseMoney(x.amount))[0] as PaymentRow;
    expect(q.leaderboardTotal('weijie', NOV, { hide: new Set([weijieLargest.id]) })).toBeLessThan(q.leaderboardTotal('weijie', NOV));
  });

  it('TC-LB-01 Office Lunch October: raj.k and meiling tie exactly and share a rank', () => {
    const lb = q.leaderboard('Office Lunch', OCT);
    const raj = lb.ranked.find((r) => r.username === 'raj.k');
    const mei = lb.ranked.find((r) => r.username === 'meiling');
    expect(raj?.total).toBe(mei?.total);
    expect(raj?.rank).toBe(mei?.rank);
    // Ties order by display name: "Mei Ling" before "Raj Kumar"; the next rank skips.
    const idx = lb.ranked.findIndex((r) => r.username === 'meiling');
    expect(lb.ranked[idx + 1]?.username).toBe('raj.k');
    expect(lb.ranked.map((r) => r.rank)).toEqual([1, 2, 2, 4]);
  });

  it('TC-LB-03/04: savings and own transfers are not in totals; hidden payments are not either', () => {
    const farahAll = q.paymentsOf('farah.saves').filter((p) => q.inMonth(p, NOV) && p.type === 'spent').reduce((x, p) => x + parseMoney(p.amount), 0);
    expect(q.leaderboardTotal('farah.saves', NOV)).toBeLessThan(farahAll);
    expect(t.payments.some((p) => p.hidden_from_leaderboards)).toBe(true);
  });

  it('E2E-09 kev.new is in exactly 5 groups; YTL Hack Crew is full with 10', () => {
    const kev = q.id('kev.new');
    expect(t.group_members.filter((m) => m.user_id === kev)).toHaveLength(5);
    expect(q.groupMembers('YTL Hack Crew')).toHaveLength(10);
    for (const u of t.users) expect(t.group_members.filter((m) => m.user_id === u.id).length).toBeLessThanOrEqual(5);
  });

  it('TC-LB-07 kev.new joined Gym Bros on the 20th', () => {
    const gym = t.groups.find((x) => x.name === 'Gym Bros');
    const m = t.group_members.find((x) => x.group_id === gym?.id && x.user_id === q.id('kev.new'));
    expect(mytParts(Date.parse(m?.joined_at ?? '')).day).toBe(20);
  });

  it('E2E-10 danieltan: ZUS Coffee >= 8 times a month under RM 30 (F05), Spotify same amount every month (F06)', () => {
    for (const m of [AUG, SEP, OCT, NOV]) {
      const zus = q.paymentsOf('danieltan').filter((p) => q.inMonth(p, m) && p.counterparty_key === 'zus coffee');
      expect(zus.length).toBeGreaterThanOrEqual(8);
      expect(zus.every((p) => parseMoney(p.amount) < 3000)).toBe(true);
      const spotify = q.paymentsOf('danieltan').filter((p) => q.inMonth(p, m) && p.counterparty_key === 'spotify');
      expect(spotify.map((p) => p.amount)).toEqual(['16.90']);
    }
  });

  it('F11 raj.k: commission moves income >= 15% from the average', () => {
    const [aug, sep, oct, nov] = [AUG, SEP, OCT, NOV].map((m) => q.income('raj.k', m)) as [number, number, number, number];
    expect(oct * 2 * 100).toBeGreaterThanOrEqual((aug + sep) * 115);
    expect(nov * 3 * 100).toBeLessThanOrEqual((aug + sep + oct) * 85);
  });

  it('weijie spends over his Wants target; farah moves money to savings (ASB) every month', () => {
    for (const m of [SEP, OCT]) {
      expect(q.bucketTotal('weijie', m, 'wants') * 100).toBeGreaterThan(q.income('weijie', m) * 30);
      expect(q.bucketTotal('farah.saves', m, 'savings')).toBe(80000);
    }
  });

  it('kev.new has only 2 weeks of history and a few payments', () => {
    const kev = q.paymentsOf('kev.new');
    expect(kev.length).toBeGreaterThan(5);
    expect(kev.length).toBeLessThan(30);
    expect(Math.min(...kev.map((p) => Date.parse(p.paid_at)))).toBeGreaterThanOrEqual(now - 14 * DAY_MS);
  });
});

describe('social graph (spec 15.4)', () => {
  const friendsOf = (u: string) => {
    const id = q.id(u);
    return t.friendships.filter((f) => f.user_a_id === id || f.user_b_id === id).length;
  };

  it('every persona has 3-9 friends, pairs stored with a < b', () => {
    for (const u of t.users) {
      expect(friendsOf(u.username)).toBeGreaterThanOrEqual(3);
      expect(friendsOf(u.username)).toBeLessThanOrEqual(9);
    }
    for (const f of t.friendships) expect(f.user_a_id < f.user_b_id).toBe(true);
  });

  it('pending kev.new -> raj.k; declined aiman.k -> weijie within the 7-day wait; block danieltan -> raj.k', () => {
    const pending = t.friend_requests.filter((r) => r.status === 'pending');
    expect(pending).toHaveLength(1);
    expect(pending[0]).toMatchObject({ from_user_id: q.id('kev.new'), to_user_id: q.id('raj.k'), decided_at: null });
    const declined = t.friend_requests.find((r) => r.status === 'declined');
    expect(declined).toMatchObject({ from_user_id: q.id('aiman.k'), to_user_id: q.id('weijie') });
    expect(now - Date.parse(declined?.decided_at ?? '')).toBeLessThan(7 * DAY_MS);
    expect(t.blocks).toEqual([expect.objectContaining({ blocker_id: q.id('danieltan'), blocked_id: q.id('raj.k') })]);
    expect(q.groupMembers('Badminton Sunday')).toEqual(expect.arrayContaining(['danieltan', 'raj.k']));
  });

  it('groups match the spec table with valid codes', () => {
    const expected: Record<string, [string, string[]]> = {
      'Housemates PJ': ['meiling', ['meiling', 'danieltan', 'weijie', 'kev.new']],
      'Office Lunch': ['raj.k', ['raj.k', 'meiling', 'weijie', 'farah.saves']],
      'Family Rahman': ['nurul.h', ['nurul.h', 'siti.a', 'hafiz.r']],
      'UM Gang': ['aiman.k', ['aiman.k', 'kev.new']],
      'Badminton Sunday': ['raj.k', ['raj.k', 'aiman.k', 'danieltan', 'kev.new']],
      'Gym Bros': ['hafiz.r', ['hafiz.r', 'weijie', 'kev.new']],
      'YTL Hack Crew': ['farah.saves', t.users.map((u) => u.username)],
    };
    expect(t.groups.map((x) => x.name)).toEqual(Object.keys(expected));
    for (const grp of t.groups) {
      const [owner, members] = expected[grp.name] as [string, string[]];
      expect(grp.owner_id).toBe(q.id(owner));
      expect(q.groupMembers(grp.name).sort()).toEqual([...members].sort());
      expect(grp.code).toMatch(/^GRP-[A-HJ-NP-Z2-9]{4}$/);
    }
  });

  it('posts are snapshots of their payment, with valid audiences and reactions', () => {
    expect(t.posts.length).toBeGreaterThanOrEqual(10);
    const byId = new Map(t.payments.map((p) => [p.id, p]));
    for (const post of t.posts) {
      const p = byId.get(post.payment_id);
      expect(p).toBeDefined();
      expect(post.amount).toBe(p?.amount);
      expect(post.counterparty_name).toBe(p?.counterparty_name);
      expect(post.author_id).toBe(p?.user_id);
      expect(p?.own_transfer).toBe(false);
      if (post.photo_key) expect(post.photo_key).toMatch(new RegExp(`^posts/${post.author_id}/[0-9a-f-]{36}\\.jpg$`));
    }
    const kinds = new Set(t.reactions.map((r) => r.kind));
    for (const k of kinds) expect(['like', 'wow', 'same', 'ouch', 'smart']).toContain(k);
    expect(s.photos.length).toBe(t.posts.filter((p) => p.photo_key).length);
  });

  it('raj.k never reacts to danieltan (block) and vice versa', () => {
    const dan = new Set(t.posts.filter((p) => p.author_id === q.id('danieltan')).map((p) => p.id));
    const raj = new Set(t.posts.filter((p) => p.author_id === q.id('raj.k')).map((p) => p.id));
    expect(t.reactions.some((r) => dan.has(r.post_id) && r.user_id === q.id('raj.k'))).toBe(false);
    expect(t.reactions.some((r) => raj.has(r.post_id) && r.user_id === q.id('danieltan'))).toBe(false);
  });

  it('notification settings default to on for all 7 events', () => {
    expect(t.notification_settings).toHaveLength(70);
    expect(t.notification_settings.every((n) => n.enabled)).toBe(true);
  });
});

/** True when `text` could come from `template` (placeholders match anything). */
function matches(template: string, text: string): boolean {
  const re = new RegExp(`^${template.split(/\{[A-Za-z0-9_]+\}/).map((part) => part.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.+')}$`, 's');
  return re.test(text);
}
