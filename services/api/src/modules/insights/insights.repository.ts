import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';
import type { Bucket, CategoryType } from '../categories/categories.rules';
import type { CounterpartyClass } from '../payments/payments.rules';
import { Insight, SummarySource } from './entities/insight.entity';
import type { Fact, FactCategory, FactPayment, PlanTargetsPct } from './facts.rules';

export interface InsightProfile {
  displayName: string;
  username: string | null;
  email: string | null;
}

export interface InsightRow {
  userId: string;
  month: string;
  facts: Fact[];
  summary: string;
  summarySource: SummarySource;
  model: string | null;
}

/** Counted payments (BR-BUD-02): saved, not deleted, not own transfers. */
const COUNTED = `p.deleted_at IS NULL AND p.own_transfer = false`;

@Injectable()
export class InsightsRepository {
  constructor(private readonly dataSource: DataSource) {}

  /** BR-INS-01: active users with at least one counted payment in [start, end). */
  async usersWithCountedPayments(start: Date, end: Date, userIds?: string[]): Promise<string[]> {
    const params: unknown[] = [start, end];
    let filter = '';
    if (userIds) {
      params.push(userIds);
      filter = 'AND p.user_id = ANY($3::uuid[])';
    }
    const rows: { user_id: string }[] = await this.dataSource.query(
      `SELECT DISTINCT p.user_id
         FROM payments p
         JOIN users u ON u.id = p.user_id AND u.status = 'active'
        WHERE ${COUNTED} AND p.paid_at >= $1 AND p.paid_at < $2 ${filter}
        ORDER BY p.user_id`,
      params,
    );
    return rows.map((r) => r.user_id);
  }

  /** Counted payments in [start, end); the user's "This is a shop/person" setting wins. */
  async countedPayments(userId: string, start: Date, end: Date): Promise<FactPayment[]> {
    const rows: {
      amount: string;
      type: CategoryType;
      category_id: string | null;
      counterparty_key: string;
      counterparty_name: string;
      counterparty_class: CounterpartyClass;
      paid_at: Date;
    }[] = await this.dataSource.query(
      `SELECT p.amount::text AS amount, p.type, p.category_id, p.counterparty_key,
              p.counterparty_name, COALESCE(o.class, p.counterparty_class) AS counterparty_class,
              p.paid_at
         FROM payments p
         LEFT JOIN counterparty_overrides o
           ON o.user_id = p.user_id AND o.counterparty_key = p.counterparty_key
          AND o.deleted_at IS NULL
        WHERE p.user_id = $1 AND ${COUNTED} AND p.paid_at >= $2 AND p.paid_at < $3
        ORDER BY p.paid_at, p.id`,
      [userId, start, end],
    );
    return rows.map((r) => ({
      amount: r.amount,
      type: r.type,
      categoryId: r.category_id,
      counterpartyKey: r.counterparty_key,
      counterpartyName: r.counterparty_name,
      counterpartyClass: r.counterparty_class,
      paidAt: new Date(r.paid_at),
    }));
  }

  /**
   * BR-INS-06: whether the user changed what the facts read after `since` (server time): a
   * payment paid in [start, end) (deleted ones too), a category, a shop/person setting or the
   * plan targets.
   */
  async changedSince(userId: string, start: Date, end: Date, since: Date): Promise<boolean> {
    const rows: { changed: boolean }[] = await this.dataSource.query(
      `SELECT EXISTS (SELECT 1 FROM payments WHERE user_id = $1 AND paid_at >= $2
                         AND paid_at < $3 AND updated_at > $4)
           OR EXISTS (SELECT 1 FROM categories WHERE user_id = $1 AND updated_at > $4)
           OR EXISTS (SELECT 1 FROM counterparty_overrides WHERE user_id = $1 AND updated_at > $4)
           OR EXISTS (SELECT 1 FROM plan_targets WHERE user_id = $1 AND updated_at > $4)
           AS changed`,
      [userId, start, end, since],
    );
    return rows[0]?.changed === true;
  }

  /** Names of non-business counterparties of the month, own transfers included (TR-AI-12). */
  async personNames(userId: string, start: Date, end: Date): Promise<string[]> {
    const rows: { counterparty_name: string }[] = await this.dataSource.query(
      `SELECT DISTINCT p.counterparty_name
         FROM payments p
         LEFT JOIN counterparty_overrides o
           ON o.user_id = p.user_id AND o.counterparty_key = p.counterparty_key
          AND o.deleted_at IS NULL
        WHERE p.user_id = $1 AND p.deleted_at IS NULL AND p.paid_at >= $2 AND p.paid_at < $3
          AND COALESCE(o.class, p.counterparty_class) <> 'business'`,
      [userId, start, end],
    );
    return rows.map((r) => r.counterparty_name);
  }

  async categories(userId: string): Promise<FactCategory[]> {
    const rows: {
      id: string;
      name: string;
      type: CategoryType;
      bucket: Bucket | null;
      counts_as_income: boolean;
    }[] = await this.dataSource.query(
      `SELECT id, name, type, bucket, counts_as_income
         FROM categories WHERE user_id = $1 AND deleted_at IS NULL`,
      [userId],
    );
    return rows.map((r) => ({
      id: r.id,
      name: r.name,
      type: r.type,
      bucket: r.bucket,
      countsAsIncome: r.counts_as_income,
    }));
  }

  async planTargets(userId: string): Promise<PlanTargetsPct | null> {
    const rows: { needs_pct: number; wants_pct: number; savings_pct: number }[] =
      await this.dataSource.query(
        `SELECT needs_pct, wants_pct, savings_pct FROM plan_targets
          WHERE user_id = $1 AND id = 'plan' AND deleted_at IS NULL`,
        [userId],
      );
    const r = rows[0];
    return r ? { needs: r.needs_pct, wants: r.wants_pct, savings: r.savings_pct } : null;
  }

  async profile(userId: string): Promise<InsightProfile | null> {
    const rows: { display_name: string; username: string | null; email: string | null }[] =
      await this.dataSource.query(
        `SELECT display_name, username::text AS username, email FROM users WHERE id = $1`,
        [userId],
      );
    const r = rows[0];
    return r ? { displayName: r.display_name, username: r.username, email: r.email } : null;
  }

  async existingUserIds(month: string, userIds: string[]): Promise<Set<string>> {
    if (userIds.length === 0) return new Set();
    const rows: { user_id: string }[] = await this.dataSource.query(
      `SELECT user_id FROM insights WHERE month = $1 AND user_id = ANY($2::uuid[])`,
      [month, userIds],
    );
    return new Set(rows.map((r) => r.user_id));
  }

  /**
   * PK (user_id, month): one insight per user and month (TC-INS-06). Without `overwrite` an
   * existing row is kept. Returns whether a row was written.
   */
  async save(row: InsightRow, overwrite: boolean): Promise<boolean> {
    const conflict = overwrite
      ? `DO UPDATE SET facts = EXCLUDED.facts, summary = EXCLUDED.summary,
           summary_source = EXCLUDED.summary_source, model = EXCLUDED.model,
           created_at = now(), updated_at = now()`
      : 'DO NOTHING';
    const rows: unknown[] = await this.dataSource.query(
      `INSERT INTO insights (user_id, month, facts, summary, summary_source, model)
       VALUES ($1, $2, $3::jsonb, $4, $5, $6)
       ON CONFLICT (user_id, month) ${conflict}
       RETURNING user_id`,
      [row.userId, row.month, JSON.stringify(row.facts), row.summary, row.summarySource, row.model],
    );
    return rows.length > 0;
  }

  find(userId: string, month: string): Promise<Insight | null> {
    return this.dataSource.manager.findOne(Insight, { where: { userId, month } });
  }

  /** Newest month first, months before `beforeMonth` when given (cursor). */
  list(userId: string, limit: number, beforeMonth?: string): Promise<Insight[]> {
    const qb = this.dataSource.manager
      .createQueryBuilder(Insight, 'i')
      .where('i.userId = :userId', { userId });
    if (beforeMonth) qb.andWhere('i.month < :beforeMonth', { beforeMonth });
    return qb.orderBy('i.month', 'DESC').limit(limit).getMany();
  }
}
