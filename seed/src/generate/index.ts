import { createHash } from 'node:crypto';
import { loadSeedData, SEED_ROOT } from '../data/load.js';
import { classify, cleanName, counterpartyKey } from '../rules/counterparty.js';
import { SEED } from '../rules/prng.js';
import { getTemplate, rawCounterparty } from '../rules/templates.js';
import { isoMyt, monthKey } from '../rules/time.js';
import { monthsFor, type Ctx } from './context.js';
import type { Snapshot, Tables } from './model.js';
import { runChecks } from './checks.js';
import { buildCrowd } from './crowd.js';
import { balanceTie, draftAllPayments, finalizePayments, type GeneratedPayment } from './payments.js';
import { buildPosts } from './posts.js';
import { buildSocial, SocialGraph } from './social.js';
import { buildUsers, userRows } from './users.js';

export const DEFAULT_NOW = '2026-11-30T12:00:00+08:00';
export const DEFAULT_CROWD_HASH_SECRET = 'local-dev-crowd-hash-secret-not-for-prod';

export interface GenerateOptions {
  now?: string;
  crowdSecret?: string;
  root?: string;
}

export interface Generated {
  snapshot: Snapshot;
  payments: GeneratedPayment[];
  ctx: Ctx;
}

/** Every business print, through every template it is paid with, must give one key and its declared class. */
function checkBusinesses(ctx: Ctx): void {
  for (const b of ctx.data.businesses.values()) {
    const keys = new Set<string>();
    for (const print of b.prints) {
      for (const { value } of b.pay) {
        const t = getTemplate(value);
        const name = cleanName(rawCounterparty(t, { amount: '1.00', merchant: print, name: print })) ?? '';
        keys.add(counterpartyKey(name));
        const cls = classify({ rawName: name, kind: t.kind });
        if (cls !== b.class) throw new Error(`business ${b.id}: "${print}" via ${t.id} is ${cls}, declared ${b.class}`);
      }
    }
    if (keys.size !== 1) throw new Error(`business ${b.id}: prints give several keys (${[...keys].join(', ')})`);
  }
}

/** Builds the whole seed in memory. Same options -> byte-identical snapshot (TR-SEED-01). */
export function generate(opts: GenerateOptions = {}): Generated {
  const nowText = opts.now ?? DEFAULT_NOW;
  const now = Date.parse(nowText);
  if (Number.isNaN(now)) throw new Error(`SEED_NOW is not a date-time: ${nowText}`);
  const crowdSecret = opts.crowdSecret ?? DEFAULT_CROWD_HASH_SECRET;
  const data = loadSeedData(opts.root ?? SEED_ROOT);
  const ctx: Ctx = { data, now, months: monthsFor(now), crowdSecret, users: new Map() };
  checkBusinesses(ctx);

  buildUsers(ctx, data);
  const base = userRows(ctx);

  const drafts = draftAllPayments(ctx);
  for (const g of data.groups) {
    if (g.tieInPreviousMonth) balanceTie(ctx, drafts, g.tieInPreviousMonth[0], g.tieInPreviousMonth[1]);
  }
  const payments = finalizePayments(ctx, drafts);
  const paymentRows = payments.map((p) => p.row);

  const crowd = buildCrowd(base.users, paymentRows, base.categories, crowdSecret);
  const social = buildSocial(ctx);
  const graph = new SocialGraph(social);
  const posts = buildPosts(ctx, payments, graph, social.groupIds);

  const tables: Tables = {
    users: base.users,
    categories: base.categories,
    plan_targets: base.plan_targets,
    my_accounts: base.my_accounts,
    payments: paymentRows,
    crowd_votes: crowd.votes,
    crowd_directory: crowd.directory,
    friendships: social.friendships,
    friend_requests: social.friend_requests,
    blocks: social.blocks,
    groups: social.groups,
    group_members: social.group_members,
    posts: posts.posts,
    post_audiences: posts.post_audiences,
    reactions: posts.reactions,
    notification_settings: base.notification_settings,
  };
  const snapshot: Snapshot = {
    meta: {
      generator: 'bolui-seed',
      seed: SEED,
      now: isoMyt(now),
      months: ctx.months.map(monthKey),
      crowdHashSecretIsDefault: crowdSecret === DEFAULT_CROWD_HASH_SECRET,
    },
    tables,
    photos: posts.photos,
  };
  const problems = runChecks(snapshot);
  if (problems.length > 0) {
    throw new Error(`seed preconditions failed:\n  - ${problems.join('\n  - ')}`);
  }
  return { snapshot, payments, ctx };
}

/** JSON form of the snapshot (photos as key + sha256 + size). */
export function snapshotJson(s: Snapshot): string {
  return JSON.stringify(
    { ...s, photos: s.photos.map((p) => ({ key: p.key, postId: p.postId, sha256: p.sha256, size: p.bytes.length })) },
    null,
    2,
  );
}

export function snapshotHash(s: Snapshot): string {
  return createHash('sha256').update(snapshotJson(s)).digest('hex');
}
