import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import type { CrowdType, DirectoryCount, VoteCandidate } from './crowd.rules';
import { CrowdVote } from './entities/crowd-vote.entity';

@Injectable()
export class CrowdDirectoryRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  /**
   * Per canonical id: how many of the user's saved business payments for key + type use it
   * (BR-CRD-01). Own transfers, deleted payments and personal categories give nothing.
   */
  async voteCandidates(
    userId: string,
    key: string,
    type: CrowdType,
    manager?: EntityManager,
  ): Promise<VoteCandidate[]> {
    const rows: { canonical_id: string; n: string; last_at: Date }[] = await this.m(manager).query(
      `SELECT CASE WHEN c.is_default THEN c.id ELSE c.canonical_id END AS canonical_id,
              COUNT(*)::text AS n, MAX(p.paid_at) AS last_at
         FROM payments p
         JOIN categories c ON c.user_id = p.user_id AND c.id = p.category_id AND c.deleted_at IS NULL
        WHERE p.user_id = $1 AND p.counterparty_key = $2 AND p.type = $3
          AND p.counterparty_class = 'business' AND p.own_transfer = false
          AND p.deleted_at IS NULL AND p.category_id IS NOT NULL
          AND (c.is_default OR c.canonical_id IS NOT NULL)
        GROUP BY 1`,
      [userId, key, type],
    );
    return rows.map((r) => ({
      canonicalId: r.canonical_id,
      count: Number(r.n),
      lastPaidAt: new Date(r.last_at),
    }));
  }

  findVoteForUpdate(
    voterHash: string,
    key: string,
    type: CrowdType,
    manager: EntityManager,
  ): Promise<CrowdVote | null> {
    return manager.findOne(CrowdVote, {
      where: { voterHash, counterpartyKey: key, type },
      lock: { mode: 'pessimistic_write' },
    });
  }

  async upsertVote(
    voterHash: string,
    key: string,
    type: CrowdType,
    canonicalId: string,
    manager: EntityManager,
  ): Promise<void> {
    await manager.query(
      `INSERT INTO crowd_votes (voter_hash, counterparty_key, type, canonical_id)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (voter_hash, counterparty_key, type)
       DO UPDATE SET canonical_id = EXCLUDED.canonical_id, updated_at = now()`,
      [voterHash, key, type, canonicalId],
    );
  }

  async deleteVote(voterHash: string, key: string, type: CrowdType, manager: EntityManager) {
    await manager.query(
      `DELETE FROM crowd_votes WHERE voter_hash = $1 AND counterparty_key = $2 AND type = $3`,
      [voterHash, key, type],
    );
  }

  async incrementDirectory(
    key: string,
    type: CrowdType,
    canonicalId: string,
    manager: EntityManager,
  ) {
    await manager.query(
      `INSERT INTO crowd_directory (counterparty_key, type, canonical_id, votes)
       VALUES ($1, $2, $3, 1)
       ON CONFLICT (counterparty_key, type, canonical_id)
       DO UPDATE SET votes = crowd_directory.votes + 1, updated_at = now()`,
      [key, type, canonicalId],
    );
  }

  /** Removes one vote; the row disappears when its last vote goes (votes > 0 CHECK). */
  async decrementDirectory(
    key: string,
    type: CrowdType,
    canonicalId: string,
    manager: EntityManager,
  ) {
    await manager.query(
      `DELETE FROM crowd_directory
        WHERE counterparty_key = $1 AND type = $2 AND canonical_id = $3 AND votes <= 1`,
      [key, type, canonicalId],
    );
    await manager.query(
      `UPDATE crowd_directory SET votes = votes - 1, updated_at = now()
        WHERE counterparty_key = $1 AND type = $2 AND canonical_id = $3`,
      [key, type, canonicalId],
    );
  }

  async listCounts(
    items: { key: string; type: CrowdType }[],
    manager?: EntityManager,
  ): Promise<(DirectoryCount & { key: string; type: CrowdType })[]> {
    if (items.length === 0) return [];
    const rows: {
      counterparty_key: string;
      type: CrowdType;
      canonical_id: string;
      votes: number;
    }[] = await this.m(manager).query(
      `SELECT d.counterparty_key, d.type, d.canonical_id, d.votes
           FROM crowd_directory d
           JOIN unnest($1::text[], $2::text[]) AS q(key, type)
             ON q.key = d.counterparty_key AND q.type = d.type`,
      [items.map((i) => i.key), items.map((i) => i.type)],
    );
    return rows.map((r) => ({
      key: r.counterparty_key,
      type: r.type,
      canonicalId: r.canonical_id,
      votes: Number(r.votes),
    }));
  }

  listVotesOf(voterHash: string, manager: EntityManager): Promise<CrowdVote[]> {
    return manager.find(CrowdVote, { where: { voterHash }, lock: { mode: 'pessimistic_write' } });
  }
}
