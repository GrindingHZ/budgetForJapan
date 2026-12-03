import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * ADR 0023: the per-shop AI category guess is replaced by one AI reading per notification
 * (POST /v1/capture/extract), which stores nothing. Its shared cache goes.
 */
export class DropAiCategoryCache1764892800000 implements MigrationInterface {
  name = 'DropAiCategoryCache1764892800000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`DROP TABLE IF EXISTS ai_category_cache`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE ai_category_cache (
        counterparty_key text NOT NULL,
        type text NOT NULL,
        canonical_id text NULL,
        confidence numeric(4,3) NULL,
        model text NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now(),
        CONSTRAINT pk_ai_category_cache PRIMARY KEY (counterparty_key, type),
        CONSTRAINT ck_ai_category_cache_type CHECK (type IN ('spent', 'received')),
        CONSTRAINT ck_ai_category_cache_confidence CHECK (confidence IS NULL OR (confidence >= 0 AND confidence <= 1))
      )`);
    await q.query(`CREATE INDEX ix_ai_category_cache_created ON ai_category_cache (created_at)`);
    await q.query(`ALTER TABLE ai_category_cache ENABLE ROW LEVEL SECURITY`);
  }
}
