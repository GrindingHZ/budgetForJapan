import { createHash } from 'node:crypto';
import { placeholderPhoto, type Rgb } from '../io/jpeg.js';
import { Rng, SEED } from '../rules/prng.js';
import { MINUTE_MS, mytDate } from '../rules/time.js';
import { uuidV7 } from '../rules/uuid.js';
import { resolveCategory, type Ctx } from './context.js';
import type { Photo, PostAudienceRow, PostRow, ReactionRow } from './model.js';
import type { GeneratedPayment } from './payments.js';
import type { SocialGraph } from './social.js';

export const REACTION_KINDS = ['like', 'wow', 'same', 'ouch', 'smart'] as const;
const iso = (ms: number) => new Date(ms).toISOString();

function rgb(hex: string): Rgb {
  const m = /^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(hex);
  if (!m) throw new Error(`bad colour ${hex}`);
  return [parseInt(m[1] as string, 16), parseInt(m[2] as string, 16), parseInt(m[3] as string, 16)];
}

export interface PostRows {
  posts: PostRow[];
  post_audiences: PostAudienceRow[];
  reactions: ReactionRow[];
  photos: Photo[];
}

export function buildPosts(
  ctx: Ctx,
  payments: readonly GeneratedPayment[],
  graph: SocialGraph,
  groupIds: Map<string, string>,
): PostRows {
  const out: PostRows = { posts: [], post_audiences: [], reactions: [], photos: [] };
  for (const u of ctx.users.values()) {
    const username = u.persona.username;
    u.persona.posts.forEach((spec, i) => {
      const rng = Rng.derive(SEED, `post|${username}|${i}`);
      const candidates = payments.filter((p) => {
        if (p.meta.username !== username || p.meta.monthIndex !== spec.month || p.row.own_transfer) return false;
        if (spec.match.business !== undefined && p.meta.businessId !== spec.match.business) return false;
        if (spec.match.person !== undefined && p.meta.personName !== spec.match.person) return false;
        if (spec.match.category !== undefined && p.meta.categoryRef !== spec.match.category) return false;
        return true;
      });
      if (candidates.length === 0) throw new Error(`${username} post #${i + 1}: no payment matches ${JSON.stringify(spec.match)} in month ${spec.month}`);
      const chosen = candidates.reduce((best, p) => {
        if (spec.pick === 'largest') {
          return p.meta.amountSen > best.meta.amountSen || (p.meta.amountSen === best.meta.amountSen && p.meta.paidAtMs > best.meta.paidAtMs) ? p : best;
        }
        return p.meta.paidAtMs > best.meta.paidAtMs ? p : best;
      });
      const created = Math.min(chosen.meta.paidAtMs + rng.int(30, 300) * MINUTE_MS, ctx.now - 20 * MINUTE_MS);
      const id = uuidV7(created, rng);
      const cat = chosen.row.category_id === null ? null : resolveCategory(u, chosen.row.category_id);
      let photoKey: string | null = null;
      if (spec.photo) {
        const bytes = placeholderPhoto(rgb(spec.photo.top), rgb(spec.photo.bottom), rgb(spec.photo.disc), {
          x: rng.int(160, 640),
          y: rng.int(120, 300),
          r: rng.int(60, 110),
        });
        // TR-MED-01 key shape: posts/{userId}/{uuid}.jpg
        photoKey = `posts/${u.row.id}/${uuidV7(created - MINUTE_MS, rng)}.jpg`;
        out.photos.push({ key: photoKey, postId: id, sha256: createHash('sha256').update(bytes).digest('hex'), bytes });
      }
      out.posts.push({
        id,
        author_id: u.row.id,
        payment_id: chosen.row.id,
        amount: chosen.row.amount,
        currency: 'MYR',
        type: chosen.row.type,
        counterparty_name: chosen.row.counterparty_name,
        category_name: cat?.name ?? null,
        category_canonical_id: cat?.canonicalId ?? null,
        color_hex: cat?.colorHex ?? null,
        paid_on: mytDate(chosen.meta.paidAtMs),
        caption: spec.caption,
        photo_key: photoKey,
        deleted_at: null,
        created_at: iso(created),
        updated_at: iso(created),
      });
      const groupIdList = spec.audience.groups.map((name) => {
        const gid = groupIds.get(name);
        if (!gid) throw new Error(`${username} post #${i + 1}: unknown group ${name}`);
        if (!graph.membersOf(gid).has(u.row.id)) throw new Error(`${username} post #${i + 1}: not a member of ${name}`);
        return gid;
      });
      if (spec.audience.friends) out.post_audiences.push({ post_id: id, audience: 'friends', group_id: null, created_at: iso(created), updated_at: iso(created) });
      for (const gid of groupIdList) out.post_audiences.push({ post_id: id, audience: 'group', group_id: gid, created_at: iso(created), updated_at: iso(created) });
      // BR-REA-01: one reaction per viewer; only users who can see the post react.
      for (const viewer of graph.viewersOf(u.row.id, { friends: spec.audience.friends, groupIds: groupIdList })) {
        if (viewer === u.row.id || !rng.chance(0.6)) continue;
        const at = Math.min(created + rng.int(5, 720) * MINUTE_MS, ctx.now - 5 * MINUTE_MS);
        out.reactions.push({ post_id: id, user_id: viewer, kind: rng.pick(REACTION_KINDS), created_at: iso(at), updated_at: iso(at) });
      }
    });
  }
  return out;
}

/** Username of a user id (for summaries). */
export function usernameOf(ctx: Ctx, userId: string): string {
  for (const u of ctx.users.values()) if (u.row.id === userId) return u.persona.username;
  throw new Error(`unknown user ${userId}`);
}

