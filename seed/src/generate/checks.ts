import { parseMoney } from '../rules/money.js';
import { DAY_MS, parseInstant, type MonthRef } from '../rules/time.js';
import type { Snapshot } from './model.js';
import { Queries } from './queries.js';
import { GROUP_CODE_PATTERN, SocialGraph } from './social.js';
import { LATEST_PAYMENT_GAP_MS } from './payments.js';

/** The four crowd keys Kevin's cold start relies on (TR-SEED-03). */
export const CROWD_KEYS: readonly { key: string; canonical: string }[] = [
  { key: 'zus coffee', canonical: 'food' },
  { key: 'jaya grocer', canonical: 'groceries' },
  { key: 'petronas', canonical: 'transport' },
  { key: 'tnb', canonical: 'bills' },
];

function months(s: Snapshot): MonthRef[] {
  return s.meta.months.map((k) => {
    const [y, m] = k.split('-').map(Number) as [number, number];
    return { year: y, month: m };
  });
}

/**
 * Every precondition the seed promises (spec 15.4 and the E2E scenarios of 17.3). Returns a
 * list of problems; empty means the snapshot is good. The generator refuses to write a seed
 * with problems, and the tests assert the same list is empty.
 */
export function runChecks(s: Snapshot): string[] {
  const problems: string[] = [];
  const fail = (msg: string) => problems.push(msg);
  const t = s.tables;
  const now = parseInstant(s.meta.now);
  const q = new Queries(t, now);
  const [, , prev, cur] = months(s) as [MonthRef, MonthRef, MonthRef, MonthRef];
  const graph = new SocialGraph(t);
  const id = (u: string) => q.id(u);

  // ---------- Friends (spec 15.4) ----------
  for (const u of t.users) {
    const n = graph.friendsOf(u.id).size;
    if (n < 3 || n > 9) fail(`${u.username} has ${n} friends (want 3-9)`);
  }
  const areFriends = (a: string, b: string) => graph.friendsOf(id(a)).has(id(b));
  const pending = t.friend_requests.find((r) => r.from_user_id === id('kev.new') && r.to_user_id === id('raj.k') && r.status === 'pending');
  if (!pending) fail('missing pending request kev.new -> raj.k');
  if (areFriends('kev.new', 'raj.k')) fail('kev.new and raj.k must not be friends');
  const declined = t.friend_requests.find((r) => r.from_user_id === id('aiman.k') && r.to_user_id === id('weijie') && r.status === 'declined');
  if (!declined?.decided_at || now - Date.parse(declined.decided_at) >= 7 * DAY_MS) fail('declined aiman.k -> weijie must be inside its 7-day wait');
  if (areFriends('aiman.k', 'weijie')) fail('aiman.k and weijie must not be friends');
  if (!t.blocks.some((b) => b.blocker_id === id('danieltan') && b.blocked_id === id('raj.k'))) fail('missing block danieltan -> raj.k');
  if (areFriends('danieltan', 'raj.k')) fail('a block removes the friendship (BR-FRD-04)');
  const badminton = q.groupMembers('Badminton Sunday');
  if (!badminton.includes('danieltan') || !badminton.includes('raj.k')) fail('danieltan and raj.k must share Badminton Sunday');
  for (const f of t.friendships) if (!(f.user_a_id < f.user_b_id)) fail('friendship not ordered a < b');

  // ---------- Groups (BR-GRP-01/02) ----------
  const codes = new Set<string>();
  for (const g of t.groups) {
    if (!GROUP_CODE_PATTERN.test(g.code)) fail(`${g.name}: bad code ${g.code}`);
    if (codes.has(g.code)) fail(`duplicate group code ${g.code}`);
    codes.add(g.code);
    const members = graph.membersOf(g.id);
    if (members.size > 10) fail(`${g.name} has ${members.size} members`);
    if (!members.has(g.owner_id)) fail(`${g.name}: owner is not a member`);
  }
  for (const u of t.users) {
    const n = graph.groupsOf(u.id).length;
    if (n > 5) fail(`${u.username} is in ${n} groups`);
  }
  if (graph.groupsOf(id('kev.new')).length !== 5) fail('kev.new must be in exactly 5 groups (E2E-09)');
  if (q.groupMembers('YTL Hack Crew').length !== 10) fail('YTL Hack Crew must have 10 members (E2E-09)');

  // ---------- Payments: shape ----------
  const latest = now - LATEST_PAYMENT_GAP_MS;
  const ids = new Set<string>();
  const dedup = new Set<string>();
  for (const p of t.payments) {
    if (ids.has(p.id)) fail(`duplicate payment id ${p.id}`);
    ids.add(p.id);
    const dk = `${p.user_id}|${p.dedup_key}`;
    if (dedup.has(dk)) fail(`duplicate dedup key for a user: ${p.dedup_key}`);
    dedup.add(dk);
    if (Date.parse(p.paid_at) > latest) fail(`payment ${p.id} is too close to now`);
    if (!/^\d+\.\d{2}$/.test(p.amount) || parseMoney(p.amount) <= 0) fail(`bad amount ${p.amount}`);
    const c = q.category(p);
    if (p.category_id !== null && (!c || c.type !== p.type)) fail(`payment ${p.id}: category ${p.category_id} does not fit ${p.type}`);
    if (p.counterparty_name.length > 120 || p.counterparty_key.length > 120) fail(`payment ${p.id}: counterparty too long`);
    if (/ah seng/i.test(p.counterparty_name) || /ah seng/i.test(p.raw_notification_text ?? '')) fail('KEDAI RUNCIT AH SENG must have no history (TR-SEED-03)');
    if (p.source === 'manual' && (p.raw_notification_text !== null || p.source_package !== null)) fail(`manual payment ${p.id} has notification fields`);
  }

  // ---------- Crowd directory (TR-SEED-03, E2E-02) ----------
  for (const { key, canonical } of CROWD_KEYS) {
    const r = q.crowd(key, 'spent');
    if (r.pickedCanonicalId !== canonical || r.voters < 5) fail(`crowd ${key}: picked ${r.pickedCanonicalId ?? 'nothing'} with ${r.voters} voters (want ${canonical}, >= 5)`);
    const payers = new Set(t.payments.filter((p) => p.counterparty_key === key && p.counterparty_class === 'business').map((p) => p.user_id));
    if (payers.size < 5) fail(`only ${payers.size} personas pay ${key}`);
  }

  // ---------- kev.new: cold start, two weeks (E2E-02/03) ----------
  const kev = q.paymentsOf('kev.new');
  if (kev.length === 0) fail('kev.new needs a few payments');
  if (kev.some((p) => Date.parse(p.paid_at) < now - 14 * DAY_MS)) fail('kev.new has history older than 2 weeks');
  if (kev.some((p) => p.counterparty_key === 'zus coffee')) fail('kev.new must have no ZUS Coffee history (crowd pick)');

  // ---------- meiling: memory pick for Jaya Grocer (E2E-01) ----------
  const mem = q.memory('meiling', 'jaya grocer', 'spent');
  if (mem.n < 3 || mem.picked !== 'groceries') fail(`meiling jaya grocer memory: n=${mem.n}, picked=${mem.picked ?? 'nothing'}`);

  // ---------- siti.a: chips, not a pick, for HAFIZ BIN RAHMAN (E2E-04) ----------
  const siti = q.memory('siti.a', 'hafiz bin rahman', 'spent');
  if (siti.n < 3 || siti.picked !== null || siti.shares.size < 2) fail(`siti.a -> hafiz memory: n=${siti.n}, picked=${siti.picked ?? 'nothing'}, categories=${siti.shares.size}`);
  if (q.paymentsOf('siti.a').some((p) => p.counterparty_key === 'hafiz bin rahman' && p.counterparty_class !== 'person')) fail('HAFIZ BIN RAHMAN must be a person');
  const fromSiti = q.paymentsOf('hafiz.r').filter((p) => p.type === 'received' && p.counterparty_key === 'siti aisyah binti ahmad');
  if (fromSiti.length < 3 || fromSiti.some((p) => p.category_id !== 'repayment')) fail('hafiz.r must receive from Siti as Repayment');

  // ---------- aiman.k: no payment this month, unranked in UM Gang ----------
  if (q.paymentsOf('aiman.k').some((p) => q.inMonth(p, cur))) fail('aiman.k must have no payments in the current month');
  const um = q.leaderboard('UM Gang', cur);
  if (!um.unranked.includes('aiman.k') || !um.ranked.some((r) => r.username === 'kev.new')) fail('UM Gang: aiman.k unranked, kev.new ranked');

  // ---------- Office Lunch (E2E-08, TC-LB-01) ----------
  const ol = q.leaderboard('Office Lunch', cur);
  const first = ol.ranked[0];
  const last = ol.ranked[ol.ranked.length - 1];
  if (ol.unranked.length > 0) fail(`Office Lunch current month has unranked members: ${ol.unranked.join(', ')}`);
  if (first?.username !== 'farah.saves' || (ol.ranked[1]?.total ?? 0) <= first.total) fail('farah.saves must be first (strictly) in Office Lunch this month');
  if (last?.username !== 'weijie' || (ol.ranked[ol.ranked.length - 2]?.total ?? Infinity) >= last.total) fail('weijie must be last (strictly) in Office Lunch this month');
  const farahLargest = q.paymentsOf('farah.saves')
    .filter((p) => q.inMonth(p, cur) && p.type === 'spent' && !p.own_transfer && q.category(p)?.bucket !== 'savings')
    .sort((a, b) => parseMoney(b.amount) - parseMoney(a.amount))[0];
  if (farahLargest && q.leaderboard('Office Lunch', cur, { hide: new Set([farahLargest.id]) }).ranked[0]?.username !== 'farah.saves') fail('hiding Farah\'s largest payment must not move her');
  const olPrev = q.leaderboard('Office Lunch', prev);
  const raj = olPrev.ranked.find((r) => r.username === 'raj.k');
  const mei = olPrev.ranked.find((r) => r.username === 'meiling');
  if (!raj || !mei || raj.total !== mei.total || raj.rank !== mei.rank) fail('raj.k and meiling must have equal previous-month totals in Office Lunch (TC-LB-01)');
  if (olPrev.ranked.filter((r) => r.total === raj?.total).length !== 2) fail('only raj.k and meiling may tie in Office Lunch last month');

  // ---------- danieltan: F05 frequent small and F06 recurring (E2E-10) ----------
  const dan = q.paymentsOf('danieltan');
  for (const m of months(s)) {
    const zus = dan.filter((p) => q.inMonth(p, m) && p.type === 'spent' && p.counterparty_key === 'zus coffee');
    if (zus.length < 8 || zus.some((p) => parseMoney(p.amount) >= 3000)) fail(`danieltan ZUS ${m.year}-${m.month}: ${zus.length} payments (want >= 8, each under RM 30)`);
    const spotify = dan.filter((p) => q.inMonth(p, m) && p.counterparty_key === 'spotify');
    if (spotify.length !== 1) fail(`danieltan Spotify ${m.year}-${m.month}: ${spotify.length} payments`);
  }
  const spotifyAmounts = new Set(dan.filter((p) => p.counterparty_key === 'spotify').map((p) => p.amount));
  if (spotifyAmounts.size !== 1) fail('danieltan Spotify must be the same amount every month (F06)');

  // ---------- raj.k: income change >= 15% (F11) ----------
  const [m0, m1] = months(s) as [MonthRef, MonthRef];
  const inc = [m0, m1, prev, cur].map((m) => q.income('raj.k', m));
  const [i0, i1, i2, i3] = inc as [number, number, number, number];
  if (i2 * 2 * 100 < (i0 + i1) * 115) fail(`raj.k previous-month income must be >= 15% above average (${inc.join(', ')})`);
  if (i3 * 3 * 100 > (i0 + i1 + i2) * 85) fail(`raj.k current income must be >= 15% below average (${inc.join(', ')})`);

  // ---------- weijie over budget; farah saves ----------
  for (const m of [m1, prev]) {
    const income = q.income('weijie', m);
    if (q.bucketTotal('weijie', m, 'wants') * 100 < income * 30) fail(`weijie must be over his Wants target in ${m.year}-${m.month}`);
    if (q.bucketTotal('farah.saves', m, 'savings') <= 0) fail(`farah.saves needs an ASB deposit in ${m.year}-${m.month}`);
  }

  // ---------- TC-LB-05: a custom category linked to Food counts in the Food tab ----------
  const linked = t.categories.find((c) => !c.is_default && c.canonical_id === 'food');
  if (!linked || !t.payments.some((p) => p.category_id === linked.id)) fail('need a used custom category that works like Food');
  if (!t.categories.some((c) => !c.is_default && c.canonical_id === null)) fail('need a personal custom category');

  // ---------- Posts (BR-PST-06, BR-REA-01) ----------
  const audiences = new Map<string, { friends: boolean; groupIds: string[] }>();
  for (const a of t.post_audiences) {
    const cur2 = audiences.get(a.post_id) ?? { friends: false, groupIds: [] };
    if (a.audience === 'friends') cur2.friends = true;
    else if (a.group_id) cur2.groupIds.push(a.group_id);
    audiences.set(a.post_id, cur2);
  }
  for (const p of t.posts) {
    const aud = audiences.get(p.id);
    if (!aud || (!aud.friends && aud.groupIds.length === 0)) fail(`post ${p.id} has no audience`);
    const viewers = new Set(graph.viewersOf(p.author_id, aud ?? { friends: false, groupIds: [] }));
    for (const r of t.reactions.filter((x) => x.post_id === p.id)) {
      if (!viewers.has(r.user_id) || r.user_id === p.author_id) fail(`reaction on ${p.id} from a user who cannot see it`);
    }
  }
  if (!t.posts.some((p) => p.photo_key !== null && p.author_id === id('danieltan'))) fail('danieltan needs posts with photos');
  return problems;
}
