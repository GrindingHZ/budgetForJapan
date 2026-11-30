import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * push_throttles: the last time a throttled push was sent per key, so the reaction push
 * (spec 7.5, TC-PSH-02: at most one per post per 10 minutes) holds across API instances.
 */
export class PushThrottles1764547200000 implements MigrationInterface {
  name = 'PushThrottles1764547200000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE push_throttles (
        key text PRIMARY KEY,
        sent_at timestamptz NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE INDEX ix_push_throttles_sent_at ON push_throttles (sent_at)`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`DROP TABLE IF EXISTS push_throttles`);
  }
}
