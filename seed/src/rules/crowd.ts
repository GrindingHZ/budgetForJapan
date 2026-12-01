import { createHmac } from 'node:crypto';
import { isCanonicalIdFor, type CategoryType } from './categories.js';

/**
 * Crowd directory rules, the same as services/api/src/modules/suggestions/crowd.rules.ts
 * (BR-CRD-01..03, Appendix A). A parity test runs both on the seeded data.
 */
export const CROWD_MIN_VOTERS = 5;
export const CROWD_PICK_PCT = 70;
export const CROWD_CHIP_PCT = 30;
export const MAX_CHIPS = 3;

/** BR-CRD-03: HMAC-SHA256(CROWD_HASH_SECRET, userId) as hex. */
export function computeVoterHash(secret: string, userId: string): string {
  return createHmac('sha256', secret).update(userId).digest('hex');
}

export interface VoteCandidate {
  canonicalId: string;
  count: number;
  lastPaidAt: number;
}

/** BR-CRD-01: the canonical id used most; ties go to the most recent, then the smaller id. */
export function chooseVote(candidates: readonly VoteCandidate[], type: CategoryType): string | null {
  let best: VoteCandidate | null = null;
  for (const c of candidates) {
    if (c.count <= 0 || !isCanonicalIdFor(c.canonicalId, type)) continue;
    if (
      best === null ||
      c.count > best.count ||
      (c.count === best.count && c.lastPaidAt > best.lastPaidAt) ||
      (c.count === best.count && c.lastPaidAt === best.lastPaidAt && c.canonicalId < best.canonicalId)
    ) {
      best = c;
    }
  }
  return best?.canonicalId ?? null;
}

/** a/b >= pct/100 in integers (TR-SUG-04). */
export function atLeastPct(part: number, whole: number, pct: number): boolean {
  return whole > 0 && part * 100 >= whole * pct;
}

export interface CrowdResult {
  voters: number;
  pickedCanonicalId: string | null;
  chips: { canonicalId: string; votes: number }[];
}

/** BR-CRD-02 on the vote counts of one key + type. */
export function evaluateCrowd(counts: readonly { canonicalId: string; votes: number }[]): CrowdResult {
  const valid = counts.filter((c) => c.votes > 0);
  const voters = valid.reduce((s, c) => s + c.votes, 0);
  const sorted = [...valid].sort((a, b) => b.votes - a.votes || a.canonicalId.localeCompare(b.canonicalId));
  const top = sorted[0];
  const picked =
    top !== undefined && voters >= CROWD_MIN_VOTERS && atLeastPct(top.votes, voters, CROWD_PICK_PCT)
      ? top.canonicalId
      : null;
  const chips = sorted
    .filter((c) => c.canonicalId !== picked && atLeastPct(c.votes, voters, CROWD_CHIP_PCT))
    .slice(0, MAX_CHIPS)
    .map((c) => ({ canonicalId: c.canonicalId, votes: c.votes }));
  return { voters, pickedCanonicalId: picked, chips };
}
