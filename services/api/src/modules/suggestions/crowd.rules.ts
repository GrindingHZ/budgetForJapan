import { createHmac } from 'node:crypto';
import { isCanonicalIdFor } from '../categories/categories.rules';

/** Appendix A constants for the crowd directory (BR-CRD-02). */
export const CROWD_MIN_VOTERS = 5;
export const CROWD_PICK_PCT = 70;
export const CROWD_CHIP_PCT = 30;
export const MAX_CHIPS = 3;

export type CrowdType = 'spent' | 'received';

/**
 * BR-CRD-03: voters are counted through a one-way keyed hash of their id, so a vote can be
 * changed or removed without storing who voted.
 */
export function computeVoterHash(secret: string, userId: string): string {
  return createHmac('sha256', secret).update(userId).digest('hex');
}

export interface VoteCandidate {
  canonicalId: string;
  /** Saved payments in categories with this canonical id. */
  count: number;
  /** Latest payment time among them (tie-break: most recent). */
  lastPaidAt: Date;
}

/**
 * BR-CRD-01: a user's vote for a key + type is the canonical id they used most, ties going to
 * the most recent. Ids that are not a default category of the same type give no vote.
 */
export function chooseVote(candidates: VoteCandidate[], type: CrowdType): string | null {
  let best: VoteCandidate | null = null;
  for (const c of candidates) {
    if (c.count <= 0 || !isCanonicalIdFor(c.canonicalId, type)) continue;
    if (
      best === null ||
      c.count > best.count ||
      (c.count === best.count && c.lastPaidAt.getTime() > best.lastPaidAt.getTime()) ||
      (c.count === best.count &&
        c.lastPaidAt.getTime() === best.lastPaidAt.getTime() &&
        c.canonicalId < best.canonicalId)
    ) {
      best = c;
    }
  }
  return best?.canonicalId ?? null;
}

export interface DirectoryCount {
  canonicalId: string;
  votes: number;
}

export interface CrowdChip {
  canonicalId: string;
  votes: number;
  /** votes / voters, for display only; thresholds use integer maths. */
  share: number;
}

export interface CrowdResult {
  voters: number;
  /** Set only with >= 5 voters and a top share >= 70% ("Most people pick this"). */
  pickedCanonicalId: string | null;
  /** Other categories with share >= 30%, highest first, at most 3 (top included when not picked). */
  chips: CrowdChip[];
}

/** a/b >= pct/100 in integers (TR-SUG-04: no floating point comparisons). */
export function atLeastPct(part: number, whole: number, pct: number): boolean {
  return whole > 0 && part * 100 >= whole * pct;
}

/** BR-CRD-02 applied to the vote counts of one key + type. */
export function evaluateCrowd(counts: DirectoryCount[]): CrowdResult {
  const valid = counts.filter((c) => c.votes > 0);
  const voters = valid.reduce((sum, c) => sum + c.votes, 0);
  const sorted = [...valid].sort(
    (a, b) => b.votes - a.votes || a.canonicalId.localeCompare(b.canonicalId),
  );
  const top = sorted[0];
  const picked =
    top !== undefined && voters >= CROWD_MIN_VOTERS && atLeastPct(top.votes, voters, CROWD_PICK_PCT)
      ? top.canonicalId
      : null;
  const chips = sorted
    .filter((c) => c.canonicalId !== picked && atLeastPct(c.votes, voters, CROWD_CHIP_PCT))
    .slice(0, MAX_CHIPS)
    .map((c) => ({ canonicalId: c.canonicalId, votes: c.votes, share: c.votes / voters }));
  return { voters, pickedCanonicalId: picked, chips };
}

/** How the directory counts change when a voter's vote goes from `before` to `after`. */
export function voteDelta(
  before: string | null,
  after: string | null,
): { decrement: string | null; increment: string | null } {
  if (before === after) return { decrement: null, increment: null };
  return { decrement: before, increment: after };
}
