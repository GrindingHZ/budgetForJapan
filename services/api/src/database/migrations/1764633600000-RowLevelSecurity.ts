import { MigrationInterface, QueryRunner } from 'typeorm';

const forOwnTables = (statement: string) => `
  DO $$
  DECLARE t record;
  BEGIN
    FOR t IN SELECT tablename FROM pg_tables
              WHERE schemaname = current_schema() AND tableowner = current_user LOOP
      EXECUTE format('ALTER TABLE %I ${statement}', t.tablename);
    END LOOP;
  END $$`;

/**
 * Supabase exposes the public schema through its Data API to anyone with the project's anon
 * key. RLS with no policies gives those roles nothing; the API connects as the table owner,
 * which RLS does not restrict. Tables added later need ENABLE ROW LEVEL SECURITY too.
 */
export class RowLevelSecurity1764633600000 implements MigrationInterface {
  name = 'RowLevelSecurity1764633600000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(forOwnTables('ENABLE ROW LEVEL SECURITY'));
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(forOwnTables('DISABLE ROW LEVEL SECURITY'));
  }
}
