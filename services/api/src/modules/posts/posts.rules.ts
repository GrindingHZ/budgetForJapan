/** Post and reaction rules (BR-PST-01..07, BR-REA-01/02). Pure: no Nest, no TypeORM. */
import { mytDateOf } from '../../common/time/time.rules';

export const CAPTION_MAX = 280;

/**
 * Posts are seen for 24 hours after they are made (like a story): then they leave every feed
 * and are 404 for everyone but the author, who finds them in the archive.
 */
export const POST_VISIBLE_HOURS = 24;

/** Posts made after this instant are still live at `now`. */
export function liveSince(now: Date): Date {
  return new Date(now.getTime() - POST_VISIBLE_HOURS * 3_600_000);
}

/** When a post made at `createdAt` stops being seen by others. */
export function visibleUntil(createdAt: Date): Date {
  return new Date(createdAt.getTime() + POST_VISIBLE_HOURS * 3_600_000);
}

export const MY_POST_STATES = ['live', 'archived'] as const;
export type MyPostState = (typeof MY_POST_STATES)[number];

/** BR-REA-01: the fixed reaction set. */
export const REACTION_KIND_LIST = ['like', 'wow', 'same', 'ouch', 'smart'] as const;
export type ReactionKindName = (typeof REACTION_KIND_LIST)[number];

export type ReactionCounts = Record<ReactionKindName, number>;

export interface AudienceInput {
  friends: boolean;
  groupIds: string[];
}

/** Trimmed caption; empty means none. Length is checked by the DTO (TC-PST-10). */
export function normalizeCaption(caption: string | null | undefined): string | null {
  if (caption === null || caption === undefined) return null;
  const c = caption.trim();
  return c.length === 0 ? null : c;
}

/** Group ids once, lower case, sorted (so a repeated create compares equal). */
export function normalizeAudience(a: AudienceInput): AudienceInput {
  return {
    friends: a.friends,
    groupIds: [...new Set(a.groupIds.map((g) => g.toLowerCase()))].sort(),
  };
}

/** BR-PST-04: Friends and/or groups; at least one; no public audience. */
export function audienceProblem(a: AudienceInput): string | null {
  return a.friends || a.groupIds.length > 0 ? null : 'Choose Friends or at least one group.';
}

/** BR-PST-01: only saved payments that are Spent or Received and not an own transfer. */
export function postablePaymentProblem(p: { ownTransfer: boolean }): 'own_transfer' | null {
  return p.ownTransfer ? 'own_transfer' : null;
}

export interface SnapshotPayment {
  amount: string;
  currency: string;
  type: 'spent' | 'received';
  counterpartyName: string;
  paidAt: Date;
}

export interface SnapshotCategory {
  name: string;
  colorHex: string;
  canonicalId: string | null;
}

export interface PostSnapshot {
  amount: string;
  currency: string;
  type: 'spent' | 'received';
  counterpartyName: string;
  categoryName: string | null;
  categoryCanonicalId: string | null;
  colorHex: string | null;
  paidOn: string;
}

/**
 * BR-PST-02/05: the post copies the server's payment at the time of sharing: exact amount,
 * counterparty, category, Spent/Received and the MYT payment date (not the time). The raw
 * notification text is never part of it.
 */
export function snapshotOf(p: SnapshotPayment, c: SnapshotCategory | null): PostSnapshot {
  return {
    amount: p.amount,
    currency: p.currency,
    type: p.type,
    counterpartyName: p.counterpartyName,
    categoryName: c?.name ?? null,
    categoryCanonicalId: c?.canonicalId ?? null,
    colorHex: c?.colorHex ?? null,
    paidOn: mytDateOf(p.paidAt),
  };
}

export interface CreateShape {
  paymentId: string | null;
  caption: string | null;
  photoKey: string | null;
  audience: AudienceInput;
}

/** TR-API-02: a repeated create is the same request when every field matches. */
export function sameCreateRequest(stored: CreateShape, incoming: CreateShape): boolean {
  const a = normalizeAudience(stored.audience);
  const b = normalizeAudience(incoming.audience);
  return (
    (stored.paymentId ?? '').toLowerCase() === (incoming.paymentId ?? '').toLowerCase() &&
    stored.caption === incoming.caption &&
    stored.photoKey === incoming.photoKey &&
    a.friends === b.friends &&
    a.groupIds.join(',') === b.groupIds.join(',')
  );
}

export function emptyReactionCounts(): ReactionCounts {
  return { like: 0, wow: 0, same: 0, ouch: 0, smart: 0 };
}

/** BR-REA-02: a count per reaction kind. Unknown kinds are ignored. */
export function reactionCounts(rows: { kind: string; n: number | string }[]): ReactionCounts {
  const counts = emptyReactionCounts();
  for (const r of rows) {
    if ((REACTION_KIND_LIST as readonly string[]).includes(r.kind)) {
      counts[r.kind as ReactionKindName] += Number(r.n);
    }
  }
  return counts;
}

/**
 * BR-REA-01 for PUT /reaction {kind}: set (or replace) the viewer's reaction. Returns whether
 * anything changed; the same kind again is a no-op (PUT is idempotent; DELETE removes).
 */
export function reactionChange(
  current: ReactionKindName | null,
  requested: ReactionKindName,
): 'added' | 'replaced' | 'unchanged' {
  if (current === null) return 'added';
  return current === requested ? 'unchanged' : 'replaced';
}

/** "<name> and N others reacted": N = reactors other than the one named (author excluded). */
export function othersCount(reactorIds: string[], reactorId: string, authorId: string): number {
  return new Set(reactorIds.filter((id) => id !== reactorId && id !== authorId)).size;
}
