import { chooseVote, computeVoterHash, type VoteCandidate } from '../rules/crowd.js';
import type { CategoryRow, CrowdDirectoryRow, CrowdVoteRow, PaymentRow } from './model.js';

/**
 * Crowd votes and directory from the seeded payments with the API's rules
 * (CrowdDirectoryRepository.voteCandidates + chooseVote): business counterparties only,
 * not own transfers, not deleted, categorised, and only categories with a canonical id
 * (defaults, or custom ones linked with "Works like"). One vote per user per key + type.
 */
export function buildCrowd(
  users: readonly { id: string }[],
  payments: readonly PaymentRow[],
  categories: readonly CategoryRow[],
  secret: string,
): { votes: CrowdVoteRow[]; directory: CrowdDirectoryRow[] } {
  const catByUser = new Map<string, CategoryRow>();
  for (const c of categories) catByUser.set(`${c.user_id}|${c.id}`, c);

  const votes: CrowdVoteRow[] = [];
  for (const user of users) {
    const groups = new Map<string, { key: string; type: 'spent' | 'received'; cands: Map<string, VoteCandidate>; lastUpdated: string }>();
    for (const p of payments) {
      if (p.user_id !== user.id) continue;
      if (p.counterparty_class !== 'business' || p.own_transfer || p.deleted_at !== null) continue;
      if (p.category_id === null || p.counterparty_key === '') continue;
      const c = catByUser.get(`${p.user_id}|${p.category_id}`);
      if (!c || c.deleted_at !== null) continue;
      const canonical = c.is_default ? c.id : c.canonical_id;
      if (canonical === null) continue;
      const gk = `${p.type}|${p.counterparty_key}`;
      let g = groups.get(gk);
      if (!g) {
        g = { key: p.counterparty_key, type: p.type, cands: new Map(), lastUpdated: p.client_updated_at };
        groups.set(gk, g);
      }
      if (p.client_updated_at > g.lastUpdated) g.lastUpdated = p.client_updated_at;
      const paid = Date.parse(p.paid_at);
      const cand = g.cands.get(canonical) ?? { canonicalId: canonical, count: 0, lastPaidAt: 0 };
      cand.count++;
      cand.lastPaidAt = Math.max(cand.lastPaidAt, paid);
      g.cands.set(canonical, cand);
    }
    const hash = computeVoterHash(secret, user.id);
    for (const g of [...groups.values()].sort((a, b) => `${a.type}|${a.key}`.localeCompare(`${b.type}|${b.key}`))) {
      const vote = chooseVote([...g.cands.values()], g.type);
      if (vote === null) continue;
      votes.push({
        voter_hash: hash,
        counterparty_key: g.key,
        type: g.type,
        canonical_id: vote,
        created_at: g.lastUpdated,
        updated_at: g.lastUpdated,
      });
    }
  }

  const dir = new Map<string, CrowdDirectoryRow>();
  for (const v of votes) {
    const k = `${v.counterparty_key}|${v.type}|${v.canonical_id}`;
    const row = dir.get(k);
    if (!row) {
      dir.set(k, { counterparty_key: v.counterparty_key, type: v.type, canonical_id: v.canonical_id, votes: 1, created_at: v.created_at, updated_at: v.updated_at });
    } else {
      row.votes++;
      if (v.created_at < row.created_at) row.created_at = v.created_at;
      if (v.updated_at > row.updated_at) row.updated_at = v.updated_at;
    }
  }
  const directory = [...dir.values()].sort((a, b) =>
    a.counterparty_key.localeCompare(b.counterparty_key) || a.type.localeCompare(b.type) || a.canonical_id.localeCompare(b.canonical_id));
  votes.sort((a, b) => a.voter_hash.localeCompare(b.voter_hash) || a.counterparty_key.localeCompare(b.counterparty_key) || a.type.localeCompare(b.type));
  return { votes, directory };
}
