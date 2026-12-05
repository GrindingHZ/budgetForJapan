import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * ADR 0025: learned notification templates. Masked skeletons with a verdict, the distinct
 * voters who saw each (promotion) and their feedback votes (rejection), both as the crowd HMAC
 * of the user id; per-channel template counts for promotion channels; daily AI-read counts
 * per voter and in total for the quota.
 */
export class LearnedTemplates1765065600000 implements MigrationInterface {
  name = 'LearnedTemplates1765065600000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE capture_templates (
        id text PRIMARY KEY,
        app text NOT NULL,
        title text NOT NULL,
        body text NOT NULL,
        is_payment boolean NOT NULL,
        type text NULL,
        counterparty_kind text NOT NULL,
        category_id text NULL,
        amount_index integer NULL,
        confidence real NOT NULL,
        status text NOT NULL DEFAULT 'candidate',
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now(),
        last_seen_at timestamptz NOT NULL DEFAULT now(),
        CONSTRAINT ck_capture_templates_type CHECK (type IS NULL OR type IN ('spent', 'received')),
        CONSTRAINT ck_capture_templates_status CHECK (status IN ('candidate', 'trusted', 'rejected'))
      )`);
    await q.query(
      `CREATE INDEX ix_capture_templates_app_status ON capture_templates (app, status)`,
    );
    await q.query(
      `CREATE INDEX ix_capture_templates_status_updated ON capture_templates (status, updated_at)`,
    );
    await q.query(`
      CREATE TABLE capture_template_seen (
        template_id text NOT NULL,
        voter_hash text NOT NULL,
        CONSTRAINT pk_capture_template_seen PRIMARY KEY (template_id, voter_hash),
        CONSTRAINT fk_capture_template_seen_template FOREIGN KEY (template_id)
          REFERENCES capture_templates(id) ON DELETE CASCADE
      )`);
    await q.query(
      `CREATE INDEX ix_capture_template_seen_voter ON capture_template_seen (voter_hash)`,
    );
    await q.query(`
      CREATE TABLE capture_template_votes (
        template_id text NOT NULL,
        voter_hash text NOT NULL,
        is_payment boolean NOT NULL,
        updated_at timestamptz NOT NULL DEFAULT now(),
        CONSTRAINT pk_capture_template_votes PRIMARY KEY (template_id, voter_hash),
        CONSTRAINT fk_capture_template_votes_template FOREIGN KEY (template_id)
          REFERENCES capture_templates(id) ON DELETE CASCADE
      )`);
    await q.query(
      `CREATE INDEX ix_capture_template_votes_voter ON capture_template_votes (voter_hash)`,
    );
    await q.query(`
      CREATE TABLE capture_channel_stats (
        app text NOT NULL,
        channel text NOT NULL,
        payments integer NOT NULL DEFAULT 0,
        non_payments integer NOT NULL DEFAULT 0,
        CONSTRAINT pk_capture_channel_stats PRIMARY KEY (app, channel)
      )`);
    await q.query(`
      CREATE TABLE ai_usage (
        scope text NOT NULL,
        day date NOT NULL,
        count integer NOT NULL DEFAULT 0,
        CONSTRAINT pk_ai_usage PRIMARY KEY (scope, day)
      )`);
    for (const t of [
      'capture_templates',
      'capture_template_seen',
      'capture_template_votes',
      'capture_channel_stats',
      'ai_usage',
    ]) {
      await q.query(`ALTER TABLE ${t} ENABLE ROW LEVEL SECURITY`);
    }
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`DROP TABLE IF EXISTS ai_usage`);
    await q.query(`DROP TABLE IF EXISTS capture_channel_stats`);
    await q.query(`DROP TABLE IF EXISTS capture_template_votes`);
    await q.query(`DROP TABLE IF EXISTS capture_template_seen`);
    await q.query(`DROP TABLE IF EXISTS capture_templates`);
  }
}
