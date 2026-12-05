import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { returningCount, returningRows } from '../../database/raw-result';
import type { CounterpartyKind } from '../ai/ai.types';
import type { CategoryType } from '../categories/categories.rules';
import {
  GLOBAL_USAGE_SCOPE,
  quotaAllowance,
  type ActiveTemplate,
  type TemplateVerdict,
} from './capture.rules';
import type { TemplateStatus } from './entities/capture-template.entity';

interface TemplateRow {
  id: string;
  app: string;
  title: string;
  body: string;
  is_payment: boolean;
  type: CategoryType | null;
  counterparty_kind: CounterpartyKind;
  category_id: string | null;
  amount_index: number | null;
  confidence: number;
  status: TemplateStatus;
  updated_at: Date;
}

export interface PublishedTemplate extends TemplateVerdict {
  status: 'trusted' | 'rejected';
  updatedAt: Date;
}

const fromRow = (r: TemplateRow) => ({
  id: r.id,
  app: r.app,
  title: r.title,
  body: r.body,
  isPayment: r.is_payment,
  type: r.type,
  counterpartyKind: r.counterparty_kind,
  categoryId: r.category_id,
  amountIndex: r.amount_index,
  confidence: Number(r.confidence),
  status: r.status,
  updatedAt: r.updated_at,
});

const COLUMNS = `id, app, title, body, is_payment, type, counterparty_kind, category_id,
  amount_index, confidence, status, updated_at`;

/** SQL of ADR 0025: templates, seen marks, votes, channel stats and the AI quota. */
@Injectable()
export class CaptureTemplatesRepository {
  constructor(private readonly dataSource: DataSource) {}

  /** The app's candidate and trusted templates, trusted first. */
  async listActive(app: string): Promise<ActiveTemplate[]> {
    const rows = await this.dataSource.query<TemplateRow[]>(
      `SELECT ${COLUMNS} FROM capture_templates
        WHERE app = $1 AND status IN ('candidate', 'trusted')
        ORDER BY (status = 'trusted') DESC, created_at, id`,
      [app],
    );
    return rows.map((r) => {
      const { updatedAt: _u, ...t } = fromRow(r);
      return t as ActiveTemplate;
    });
  }

  /**
   * Inserts a candidate unless the id exists. Returns 'inserted', or the existing row's
   * status (a rejected one is left alone).
   */
  async insertCandidate(t: TemplateVerdict): Promise<'inserted' | TemplateStatus | null> {
    const inserted = await this.dataSource.query<{ id: string }[]>(
      `INSERT INTO capture_templates (id, app, title, body, is_payment, type, counterparty_kind,
         category_id, amount_index, confidence, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'candidate')
       ON CONFLICT (id) DO NOTHING RETURNING id`,
      [
        t.id,
        t.app,
        t.title,
        t.body,
        t.isPayment,
        t.type,
        t.counterpartyKind,
        t.categoryId,
        t.amountIndex,
        t.confidence,
      ],
    );
    if (inserted.length > 0) return 'inserted';
    const [row] = await this.dataSource.query<{ status: TemplateStatus }[]>(
      `SELECT status FROM capture_templates WHERE id = $1`,
      [t.id],
    );
    return row?.status ?? null;
  }

  /**
   * Adds the voter's seen mark to each template (not rejected ones), bumps last_seen_at and
   * returns the seen counts of candidates, for promotion.
   */
  async markSeen(
    ids: string[],
    voterHash: string,
  ): Promise<{ id: string; app: string; seen: number }[]> {
    if (ids.length === 0) return [];
    await this.dataSource.query(
      `INSERT INTO capture_template_seen (template_id, voter_hash)
       SELECT id, $2 FROM capture_templates WHERE id = ANY($1::text[]) AND status <> 'rejected'
       ON CONFLICT DO NOTHING`,
      [ids, voterHash],
    );
    await this.dataSource.query(
      `UPDATE capture_templates SET last_seen_at = now() WHERE id = ANY($1::text[])`,
      [ids],
    );
    const rows = await this.dataSource.query<{ id: string; app: string; seen: string }[]>(
      `SELECT t.id, t.app, (SELECT COUNT(*) FROM capture_template_seen s
                             WHERE s.template_id = t.id)::text AS seen
         FROM capture_templates t
        WHERE t.id = ANY($1::text[]) AND t.status = 'candidate'`,
      [ids],
    );
    return rows.map((r) => ({ id: r.id, app: r.app, seen: Number(r.seen) }));
  }

  /** Candidate → trusted. Returns the apps of the templates that changed. */
  async promote(ids: string[]): Promise<string[]> {
    if (ids.length === 0) return [];
    const raw: unknown = await this.dataSource.query(
      `UPDATE capture_templates SET status = 'trusted', updated_at = now()
        WHERE id = ANY($1::text[]) AND status = 'candidate' RETURNING app`,
      [ids],
    );
    return returningRows<{ app: string }>(raw).map((r) => r.app);
  }

  async bumpChannel(app: string, channel: string, isPayment: boolean): Promise<void> {
    await this.dataSource.query(
      `INSERT INTO capture_channel_stats (app, channel, payments, non_payments)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (app, channel) DO UPDATE SET
         payments = capture_channel_stats.payments + EXCLUDED.payments,
         non_payments = capture_channel_stats.non_payments + EXCLUDED.non_payments`,
      [app, channel, isPayment ? 1 : 0, isPayment ? 0 : 1],
    );
  }

  /** Trusted (and, with `since`, rejected) templates changed after `since`, oldest first. */
  async listPublished(since: Date | null): Promise<PublishedTemplate[]> {
    const rows = await this.dataSource.query<TemplateRow[]>(
      since
        ? `SELECT ${COLUMNS} FROM capture_templates
            WHERE status IN ('trusted', 'rejected') AND updated_at > $1
            ORDER BY updated_at, id`
        : `SELECT ${COLUMNS} FROM capture_templates WHERE status = 'trusted'
            ORDER BY updated_at, id`,
      since ? [since] : [],
    );
    return rows.map((r) => fromRow(r) as PublishedTemplate);
  }

  async listPaymentFreeChannels(): Promise<
    { app: string; channel: string; payments: number; nonPayments: number }[]
  > {
    const rows = await this.dataSource.query<
      { app: string; channel: string; payments: number; non_payments: number }[]
    >(
      `SELECT app, channel, payments, non_payments FROM capture_channel_stats
        WHERE payments = 0 ORDER BY app, channel`,
    );
    return rows.map((r) => ({
      app: r.app,
      channel: r.channel,
      payments: Number(r.payments),
      nonPayments: Number(r.non_payments),
    }));
  }

  /**
   * Stores each voter's latest vote on templates that exist (unknown ids are skipped) and
   * returns the agree/disagree counts of those templates.
   */
  async vote(
    items: { templateId: string; isPayment: boolean }[],
    voterHash: string,
  ): Promise<{ id: string; status: TemplateStatus; agree: number; disagree: number }[]> {
    if (items.length === 0) return [];
    const ids = items.map((i) => i.templateId);
    await this.dataSource.query(
      `INSERT INTO capture_template_votes (template_id, voter_hash, is_payment, updated_at)
       SELECT t.id, $3, v.is_payment, now()
         FROM unnest($1::text[], $2::boolean[]) AS v(id, is_payment)
         JOIN capture_templates t ON t.id = v.id
       ON CONFLICT (template_id, voter_hash)
       DO UPDATE SET is_payment = EXCLUDED.is_payment, updated_at = now()`,
      [ids, items.map((i) => i.isPayment), voterHash],
    );
    const rows = await this.dataSource.query<
      { id: string; status: TemplateStatus; agree: string; disagree: string }[]
    >(
      `SELECT t.id, t.status,
              COUNT(v.voter_hash) FILTER (WHERE v.is_payment = t.is_payment)::text AS agree,
              COUNT(v.voter_hash) FILTER (WHERE v.is_payment <> t.is_payment)::text AS disagree
         FROM capture_templates t
         LEFT JOIN capture_template_votes v ON v.template_id = t.id
        WHERE t.id = ANY($1::text[])
        GROUP BY t.id, t.status`,
      [ids],
    );
    return rows.map((r) => ({
      id: r.id,
      status: r.status,
      agree: Number(r.agree),
      disagree: Number(r.disagree),
    }));
  }

  /** → rejected (updated_at bumped so phones drop it). Returns the apps that changed. */
  async reject(ids: string[]): Promise<string[]> {
    if (ids.length === 0) return [];
    const raw: unknown = await this.dataSource.query(
      `UPDATE capture_templates SET status = 'rejected', updated_at = now()
        WHERE id = ANY($1::text[]) AND status <> 'rejected' RETURNING app`,
      [ids],
    );
    return returningRows<{ app: string }>(raw).map((r) => r.app);
  }

  /**
   * Reserves up to `wanted` AI reads for the voter on `day`, within both daily limits, and
   * returns how many were granted. The usage rows are locked in a fixed order.
   */
  async reserveAiReads(
    voterHash: string,
    day: string,
    wanted: number,
    limits: { user: number; global: number },
  ): Promise<number> {
    if (wanted <= 0) return 0;
    const scopes = [voterHash, GLOBAL_USAGE_SCOPE].sort();
    return this.dataSource.transaction(async (m) => {
      await m.query(
        `INSERT INTO ai_usage (scope, day, count)
         SELECT s, $2::date, 0 FROM unnest($1::text[]) AS s
         ON CONFLICT DO NOTHING`,
        [scopes, day],
      );
      const rows = await m.query<{ scope: string; count: number }[]>(
        `SELECT scope, count FROM ai_usage WHERE day = $2::date AND scope = ANY($1::text[])
          ORDER BY scope FOR UPDATE`,
        [scopes, day],
      );
      const used = (scope: string) => Number(rows.find((r) => r.scope === scope)?.count ?? 0);
      const granted = quotaAllowance(
        wanted,
        { user: used(voterHash), global: used(GLOBAL_USAGE_SCOPE) },
        limits,
      );
      if (granted > 0) {
        await m.query(
          `UPDATE ai_usage SET count = count + $3 WHERE day = $2::date AND scope = ANY($1::text[])`,
          [scopes, day, granted],
        );
      }
      return granted;
    });
  }

  /** Account deletion: the voter's seen marks and votes (they hold only the hash). */
  async removeVoter(voterHash: string, manager: EntityManager): Promise<number> {
    const seen: unknown = await manager.query(
      `DELETE FROM capture_template_seen WHERE voter_hash = $1 RETURNING template_id`,
      [voterHash],
    );
    const votes: unknown = await manager.query(
      `DELETE FROM capture_template_votes WHERE voter_hash = $1 RETURNING template_id`,
      [voterHash],
    );
    return returningCount(seen) + returningCount(votes);
  }
}
