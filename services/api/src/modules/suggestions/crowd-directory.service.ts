import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { AppConfig } from '../../config/app-config';
import {
  chooseVote,
  computeVoterHash,
  CrowdResult,
  CrowdType,
  evaluateCrowd,
  voteDelta,
} from './crowd.rules';
import { CrowdDirectoryRepository } from './crowd-directory.repository';

/**
 * Crowd directory (BR-CRD-01..03). recomputeVote runs inside the sync transaction for every
 * applied business payment change, and for the old key when the key or class changed
 * (TR-SYN-14). The lookup endpoint uses lookup().
 */
@Injectable()
export class CrowdDirectoryService {
  constructor(
    private readonly repo: CrowdDirectoryRepository,
    private readonly config: AppConfig,
    private readonly dataSource: DataSource,
  ) {}

  voterHash(userId: string): string {
    return computeVoterHash(this.config.crowdHashSecret, userId);
  }

  /**
   * Recalculates one user's vote for key + type from their saved payments and moves the
   * directory counts in the same transaction. Returns the vote now stored (null = none).
   */
  async recomputeVote(
    userId: string,
    key: string,
    type: CrowdType,
    manager?: EntityManager,
  ): Promise<string | null> {
    if (!manager) {
      return this.dataSource.transaction((m) => this.recomputeVote(userId, key, type, m));
    }
    const hash = this.voterHash(userId);
    const existing = await this.repo.findVoteForUpdate(hash, key, type, manager);
    const candidates = await this.repo.voteCandidates(userId, key, type, manager);
    const vote = chooseVote(candidates, type);
    const before = existing?.canonicalId ?? null;
    const { decrement, increment } = voteDelta(before, vote);
    if (vote === null) {
      if (existing) await this.repo.deleteVote(hash, key, type, manager);
    } else if (vote !== before) {
      await this.repo.upsertVote(hash, key, type, vote, manager);
    }
    if (decrement) await this.repo.decrementDirectory(key, type, decrement, manager);
    if (increment) await this.repo.incrementDirectory(key, type, increment, manager);
    return vote;
  }

  /** Removes every vote of a user (account deletion, BR-ACC-08). Returns how many. */
  async removeAllVotes(userId: string, manager: EntityManager): Promise<number> {
    const hash = this.voterHash(userId);
    const votes = await this.repo.listVotesOf(hash, manager);
    for (const v of votes) {
      await this.repo.deleteVote(hash, v.counterpartyKey, v.type, manager);
      await this.repo.decrementDirectory(v.counterpartyKey, v.type, v.canonicalId, manager);
    }
    return votes.length;
  }

  /** Crowd result per key + type (BR-CRD-02), for the suggestions lookup endpoint. */
  async lookup(
    items: { key: string; type: CrowdType }[],
    manager?: EntityManager,
  ): Promise<Map<string, CrowdResult>> {
    const rows = await this.repo.listCounts(items, manager);
    const out = new Map<string, CrowdResult>();
    for (const item of items) {
      const counts = rows.filter((r) => r.key === item.key && r.type === item.type);
      out.set(CrowdDirectoryService.itemKey(item.key, item.type), evaluateCrowd(counts));
    }
    return out;
  }

  static itemKey(key: string, type: CrowdType): string {
    return `${type}:${key}`;
  }
}
