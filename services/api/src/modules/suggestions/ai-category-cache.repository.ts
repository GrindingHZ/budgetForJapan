import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';
import type { CategoryType } from '../categories/categories.rules';
import type { LookupItem, ValidGuess } from './suggestions.rules';

export interface CachedGuess {
  key: string;
  type: CategoryType;
  canonicalId: string | null;
  /** Thousandths; null when the row holds no answer. */
  confidenceMilli: number | null;
}

/** Shared AI guess cache (BR-AIG-05). Rows hold no personal data. */
@Injectable()
export class AiCategoryCacheRepository {
  constructor(private readonly dataSource: DataSource) {}

  /** Rows for the items written after `since` (older ones are expired). */
  async findFresh(items: LookupItem[], since: Date): Promise<CachedGuess[]> {
    if (items.length === 0) return [];
    const rows: {
      counterparty_key: string;
      type: CategoryType;
      canonical_id: string | null;
      confidence: string | null;
    }[] = await this.dataSource.query(
      `SELECT c.counterparty_key, c.type, c.canonical_id, c.confidence::text AS confidence
         FROM ai_category_cache c
         JOIN unnest($1::text[], $2::text[]) AS q(key, type)
           ON q.key = c.counterparty_key AND q.type = c.type
        WHERE c.created_at > $3`,
      [items.map((i) => i.key), items.map((i) => i.type), since],
    );
    return rows.map((r) => ({
      key: r.counterparty_key,
      type: r.type,
      canonicalId: r.canonical_id,
      confidenceMilli: r.confidence === null ? null : Math.round(Number(r.confidence) * 1000),
    }));
  }

  /** Stores valid answers; a re-asked key restarts its 30 days. */
  async upsert(type: CategoryType, guesses: ValidGuess[], model: string): Promise<void> {
    if (guesses.length === 0) return;
    await this.dataSource.query(
      `INSERT INTO ai_category_cache (counterparty_key, type, canonical_id, confidence, model)
       SELECT g.key, $2, g.canonical_id, g.confidence, $3
         FROM unnest($1::text[], $4::text[], $5::numeric[]) AS g(key, canonical_id, confidence)
       ON CONFLICT (counterparty_key, type) DO UPDATE
         SET canonical_id = EXCLUDED.canonical_id, confidence = EXCLUDED.confidence,
             model = EXCLUDED.model, created_at = now(), updated_at = now()`,
      [
        guesses.map((g) => g.key),
        type,
        model,
        guesses.map((g) => g.canonicalId),
        guesses.map((g) => (g.confidenceMilli / 1000).toFixed(3)),
      ],
    );
  }
}
