import { Rng, SEED } from '../rules/prng.js';
import { DAY_MS, HOUR_MS, MINUTE_MS } from '../rules/time.js';
import { uuidV7 } from '../rules/uuid.js';
import { startOfMytDay, userCtx, type Ctx } from './context.js';
import type { BlockRow, FriendRequestRow, FriendshipRow, GroupMemberRow, GroupRow } from './model.js';

/** BR-GRP-02: A-Z and 2-9 without O, I, 0, 1. */
export const GROUP_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export const GROUP_CODE_PATTERN = /^GRP-[A-HJ-NP-Z2-9]{4}$/;

const iso = (ms: number) => new Date(ms).toISOString();

/** A time on the day `days` before now, between 09:00 and 22:59 MYT, never after now. */
function dayTime(ctx: Ctx, rng: Rng, days: number): number {
  const t = startOfMytDay(ctx.now - days * DAY_MS) + rng.int(9, 22) * HOUR_MS + rng.int(0, 59) * MINUTE_MS;
  return Math.min(t, ctx.now - 15 * MINUTE_MS);
}

export interface SocialRows {
  friendships: FriendshipRow[];
  friend_requests: FriendRequestRow[];
  blocks: BlockRow[];
  groups: GroupRow[];
  group_members: GroupMemberRow[];
  /** group name -> id */
  groupIds: Map<string, string>;
}

export function buildSocial(ctx: Ctx): SocialRows {
  const { friends, groups: groupSpecs } = ctx.data;
  const rng = Rng.derive(SEED, 'social');

  const friendships: FriendshipRow[] = friends.friendships.map((f) => {
    const a = userCtx(ctx, f.a).row.id;
    const b = userCtx(ctx, f.b).row.id;
    const at = iso(dayTime(ctx, rng, f.sinceDaysAgo));
    // ck_friendships_order: user_a_id < user_b_id (uuid order = lower-case hex order).
    return { user_a_id: a < b ? a : b, user_b_id: a < b ? b : a, created_at: at, updated_at: at };
  });

  const friend_requests: FriendRequestRow[] = friends.requests.map((r) => {
    const created = dayTime(ctx, rng, r.createdDaysAgo);
    const decided = r.decidedDaysAgo === null ? null : Math.max(created + HOUR_MS, dayTime(ctx, rng, r.decidedDaysAgo));
    return {
      id: uuidV7(created, rng),
      from_user_id: userCtx(ctx, r.from).row.id,
      to_user_id: userCtx(ctx, r.to).row.id,
      status: r.status,
      decided_at: decided === null ? null : iso(decided),
      created_at: iso(created),
      updated_at: iso(decided ?? created),
    };
  });

  const blocks: BlockRow[] = friends.blocks.map((b) => {
    const at = iso(dayTime(ctx, rng, b.createdDaysAgo));
    return { blocker_id: userCtx(ctx, b.blocker).row.id, blocked_id: userCtx(ctx, b.blocked).row.id, created_at: at, updated_at: at };
  });

  const groups: GroupRow[] = [];
  const group_members: GroupMemberRow[] = [];
  const groupIds = new Map<string, string>();
  const codes = new Set<string>();
  for (const g of groupSpecs) {
    const created = dayTime(ctx, rng, g.createdDaysAgo);
    const id = uuidV7(created, rng);
    let code: string;
    do {
      code = 'GRP-';
      for (let i = 0; i < 4; i++) code += GROUP_CODE_ALPHABET[rng.index(GROUP_CODE_ALPHABET.length)];
    } while (codes.has(code));
    codes.add(code);
    groupIds.set(g.name, id);
    groups.push({
      id,
      name: g.name,
      owner_id: userCtx(ctx, g.owner).row.id,
      code,
      code_created_at: iso(created),
      created_at: iso(created),
      updated_at: iso(created),
    });
    group_members.push({ group_id: id, user_id: userCtx(ctx, g.owner).row.id, joined_at: iso(created), created_at: iso(created), updated_at: iso(created) });
    for (const m of g.members) {
      const joined = Math.max(created + MINUTE_MS, dayTime(ctx, rng, m.joinedDaysAgo));
      group_members.push({ group_id: id, user_id: userCtx(ctx, m.user).row.id, joined_at: iso(joined), created_at: iso(joined), updated_at: iso(joined) });
    }
  }
  return { friendships, friend_requests, blocks, groups, group_members, groupIds };
}

/** Pure social queries over the rows (BR-PST-06, BR-FRD-04). */
export class SocialGraph {
  private readonly friends = new Map<string, Set<string>>();
  private readonly blocked = new Set<string>();
  private readonly members = new Map<string, Set<string>>();

  constructor(rows: Pick<SocialRows, 'friendships' | 'blocks' | 'group_members'>) {
    const add = (a: string, b: string) => {
      const s = this.friends.get(a) ?? new Set<string>();
      s.add(b);
      this.friends.set(a, s);
    };
    for (const f of rows.friendships) {
      add(f.user_a_id, f.user_b_id);
      add(f.user_b_id, f.user_a_id);
    }
    for (const b of rows.blocks) this.blocked.add(`${b.blocker_id}|${b.blocked_id}`);
    for (const m of rows.group_members) {
      const s = this.members.get(m.group_id) ?? new Set<string>();
      s.add(m.user_id);
      this.members.set(m.group_id, s);
    }
  }

  friendsOf(userId: string): Set<string> {
    return this.friends.get(userId) ?? new Set();
  }

  membersOf(groupId: string): Set<string> {
    return this.members.get(groupId) ?? new Set();
  }

  isBlockedEitherWay(a: string, b: string): boolean {
    return this.blocked.has(`${a}|${b}`) || this.blocked.has(`${b}|${a}`);
  }

  groupsOf(userId: string): string[] {
    return [...this.members.entries()].filter(([, s]) => s.has(userId)).map(([g]) => g);
  }

  /** BR-PST-06: the author, friends (if Friends), members of each chosen group; never blocked. */
  viewersOf(authorId: string, audience: { friends: boolean; groupIds: string[] }): string[] {
    const out = new Set<string>([authorId]);
    if (audience.friends) for (const f of this.friendsOf(authorId)) out.add(f);
    for (const g of audience.groupIds) for (const m of this.membersOf(g)) out.add(m);
    return [...out].filter((v) => v === authorId || !this.isBlockedEitherWay(authorId, v)).sort();
  }
}
