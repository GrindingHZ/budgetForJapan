/** Pure sync rules (spec 12.6, 13.6). */

export const SYNC_ENTITIES = [
  'payment',
  'category',
  'plan_targets',
  'my_account',
  'counterparty_override',
] as const;
export type SyncEntityName = (typeof SYNC_ENTITIES)[number];

export const SYNC_OPS = ['upsert', 'delete'] as const;
export type SyncOp = (typeof SYNC_OPS)[number];

export const PUSH_MAX_CHANGES = 200;
export const PULL_MAX_LIMIT = 500;
/** TR-SYN-11: an updatedAt more than 5 minutes ahead of server time is clamped. */
export const FUTURE_CLAMP_MS = 5 * 60 * 1000;
/** TR-SYN-06: tombstones are purged after 90 days. */
export const TOMBSTONE_RETENTION_DAYS = 90;

export interface LwwStored {
  clientUpdatedAt: Date;
  deviceId: string;
}

export interface LwwIncoming {
  updatedAt: Date;
  deviceId: string;
}

/**
 * insert  - no stored row
 * apply   - incoming is later, or equal time and the incoming deviceId sorts higher
 * same    - the very same write again (same time and device): idempotent, nothing to do
 * stale   - the stored row wins; the caller returns it
 */
export type LwwDecision = 'insert' | 'apply' | 'same' | 'stale';

/** TR-SYN-10 last write wins with deviceId tiebreak (plain code-unit string order). */
export function decideLww(stored: LwwStored | null, incoming: LwwIncoming): LwwDecision {
  if (stored === null) return 'insert';
  const a = incoming.updatedAt.getTime();
  const b = stored.clientUpdatedAt.getTime();
  if (a > b) return 'apply';
  if (a < b) return 'stale';
  if (incoming.deviceId === stored.deviceId) return 'same';
  return incoming.deviceId > stored.deviceId ? 'apply' : 'stale';
}

/** TR-SYN-11. */
export function clampUpdatedAt(updatedAt: Date, now: Date): Date {
  return updatedAt.getTime() - now.getTime() > FUTURE_CLAMP_MS
    ? new Date(now.getTime())
    : updatedAt;
}

/**
 * Pull cursor (opaque to the phone, TR-API-03). Normally the last change_seq seen, as a decimal
 * string ("1234"). When that seq is below the user's tombstone watermark (only possible while
 * re-pulling from the start), the cursor also carries the watermark the phone has already
 * caught up with: "1234.5678". "0" or no cursor = from the start.
 */
export interface PullCursor {
  seq: bigint;
  /** Highest purged tombstone seq this cursor already accounts for. */
  ack: bigint;
}

export const CURSOR_PATTERN = /^\d{1,19}(\.\d{1,19})?$/;

export function parseCursor(raw: string | undefined): PullCursor {
  if (raw === undefined || raw === '') return { seq: 0n, ack: 0n };
  if (!CURSOR_PATTERN.test(raw)) throw new Error('Invalid cursor');
  const [seq, ack] = raw.split('.');
  return { seq: BigInt(seq), ack: ack === undefined ? 0n : BigInt(ack) };
}

export function formatCursor(seq: bigint, watermark: bigint | null): string {
  return watermark !== null && seq < watermark ? `${seq}.${watermark}` : seq.toString();
}

/**
 * TR-SYN-06 / TC-SYN-11: a cursor below the highest purged tombstone of the user may have
 * missed a delete, so the phone must do a full re-pull. A full pull (seq 0) never is, and
 * neither is a cursor issued after that purge (ack >= watermark).
 */
export function needsFullResync(cursor: PullCursor, purgedThroughSeq: bigint | null): boolean {
  return (
    cursor.seq > 0n &&
    purgedThroughSeq !== null &&
    cursor.seq < purgedThroughSeq &&
    cursor.ack < purgedThroughSeq
  );
}

export interface Sequenced {
  changeSeq: string;
}

/**
 * TR-SYN-13: merges per-entity lists (each sorted, each fetched with limit + 1) into one list
 * ordered by change_seq, cut at limit.
 */
export function mergeChanges<T extends Sequenced>(
  lists: T[][],
  limit: number,
): { items: T[]; hasMore: boolean } {
  const all = lists.flat().sort((x, y) => {
    const a = BigInt(x.changeSeq);
    const b = BigInt(y.changeSeq);
    return a < b ? -1 : a > b ? 1 : 0;
  });
  return { items: all.slice(0, limit), hasMore: all.length > limit };
}

/** BR-BUD-07: whole numbers 0–100 adding up to 100. */
export function planTargetProblems(p: {
  needsPct: number;
  wantsPct: number;
  savingsPct: number;
}): string[] {
  const values = [p.needsPct, p.wantsPct, p.savingsPct];
  const problems: string[] = [];
  if (values.some((v) => !Number.isInteger(v) || v < 0 || v > 100)) {
    problems.push('targets must be whole numbers from 0 to 100');
  }
  if (values.reduce((s, v) => s + v, 0) !== 100)
    problems.push('The three parts must add up to 100%.');
  return problems;
}
