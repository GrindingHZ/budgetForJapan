import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager, ObjectLiteral, EntityTarget } from 'typeorm';
import { CounterpartyOverride } from './entities/counterparty-override.entity';
import { MyAccount } from './entities/my-account.entity';
import { PlanTarget } from './entities/plan-target.entity';
import { SyncWatermark } from './entities/sync-watermark.entity';

/** Tables owned by sync (plan, my accounts, overrides, watermarks) plus sync plumbing. */
@Injectable()
export class SyncRepository {
  constructor(private readonly dataSource: DataSource) {}

  get dataSourceRef(): DataSource {
    return this.dataSource;
  }

  async nextChangeSeq(m: EntityManager): Promise<string> {
    const rows: { seq: string }[] = await m.query(`SELECT nextval('sync_change_seq')::text AS seq`);
    return rows[0].seq;
  }

  /** Serialises pushes of one user, so change_seq commits in order for that user's pulls. */
  async lockUser(userId: string, m: EntityManager): Promise<void> {
    await m.query(`SELECT pg_advisory_xact_lock(hashtextextended($1, 42))`, [userId]);
  }

  findForUpdate<T extends ObjectLiteral>(
    target: EntityTarget<T>,
    where: Record<string, string>,
    m: EntityManager,
  ): Promise<T | null> {
    return m.findOne(target, { where: where as never, lock: { mode: 'pessimistic_write' } });
  }

  save<T extends ObjectLiteral>(target: EntityTarget<T>, row: T, m: EntityManager): Promise<T> {
    return m.save(target, row);
  }

  listChangedSince<T extends ObjectLiteral>(
    target: EntityTarget<T>,
    userId: string,
    since: string,
    limit: number,
    m: EntityManager,
  ): Promise<T[]> {
    return m
      .createQueryBuilder(target, 'r')
      .where('r.userId = :userId AND r.changeSeq > :since', { userId, since })
      .orderBy('r.changeSeq', 'ASC')
      .limit(limit)
      .getMany();
  }

  async watermarkOf(userId: string, m?: EntityManager): Promise<bigint | null> {
    const row = await (m ?? this.dataSource.manager).findOne(SyncWatermark, { where: { userId } });
    return row ? BigInt(row.purgedThroughSeq) : null;
  }

  /**
   * Deletes tombstones older than the cutoff from every synced table and raises each user's
   * watermark to the highest purged change_seq (TR-SYN-06). Returns rows purged per table.
   */
  async purgeTombstones(cutoff: Date): Promise<Record<string, number>> {
    return this.dataSource.transaction(async (m) => {
      const out: Record<string, number> = {};
      for (const table of [
        'payments',
        'categories',
        'plan_targets',
        'my_accounts',
        'counterparty_overrides',
      ]) {
        const rows: { user_id: string; max_seq: string; n: string }[] = await m.query(
          `WITH d AS (
             DELETE FROM ${table} WHERE deleted_at IS NOT NULL AND deleted_at < $1
             RETURNING user_id, change_seq)
           SELECT user_id, MAX(change_seq)::text AS max_seq, COUNT(*)::text AS n FROM d GROUP BY user_id`,
          [cutoff],
        );
        out[table] = rows.reduce((s, r) => s + Number(r.n), 0);
        for (const r of rows) {
          await m.query(
            `INSERT INTO sync_watermarks (user_id, purged_through_seq) VALUES ($1, $2)
             ON CONFLICT (user_id) DO UPDATE
               SET purged_through_seq = GREATEST(sync_watermarks.purged_through_seq, EXCLUDED.purged_through_seq),
                   updated_at = now()`,
            [r.user_id, r.max_seq],
          );
        }
      }
      return out;
    });
  }
}

export const SYNC_OWNED_TARGETS = { PlanTarget, MyAccount, CounterpartyOverride };
