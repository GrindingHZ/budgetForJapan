import type pg from 'pg';
import { TABLE_ORDER, type Snapshot, type Tables } from '../generate/model.js';

/** Postgres allows 65535 bind parameters per statement. */
const MAX_PARAMS = 60000;

export interface WriteOptions {
  /** Restart sync_change_seq at 1 so change_seq values are the same on every run. */
  restartSequence: boolean;
}

export async function appTables(client: pg.ClientBase): Promise<string[]> {
  const rows = await client.query<{ tablename: string }>(
    `SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> 'typeorm_migrations' ORDER BY tablename`,
  );
  return rows.rows.map((r) => r.tablename);
}

async function insertRows(client: pg.ClientBase, table: string, rows: readonly object[]): Promise<void> {
  if (rows.length === 0) return;
  const cols = Object.keys(rows[0] as object);
  const perBatch = Math.max(1, Math.floor(MAX_PARAMS / cols.length));
  for (let i = 0; i < rows.length; i += perBatch) {
    const batch = rows.slice(i, i + perBatch);
    const params: unknown[] = [];
    const tuples = batch.map((row) => {
      const r = row as Record<string, unknown>;
      const slots = cols.map((c) => {
        params.push(r[c]);
        return `$${params.length}`;
      });
      return `(${slots.join(', ')})`;
    });
    const colList = cols.map((c) => `"${c}"`).join(', ');
    await client.query(`INSERT INTO ${table} (${colList}) VALUES ${tuples.join(', ')}`, params);
  }
}

/**
 * Reset + insert in one transaction: empty every app table (the migrations table stays),
 * optionally restart sync_change_seq, then insert the snapshot in foreign-key order. Synced
 * rows get change_seq from the sequence default, in insert order, so they pull like rows a
 * phone pushed (TR-SEED-01 "written as already synced").
 */
export async function writeSnapshot(
  client: pg.ClientBase,
  tables: Tables,
  opts: WriteOptions,
): Promise<Record<string, number>> {
  const existing = await appTables(client);
  const missing = TABLE_ORDER.filter((t) => !existing.includes(t));
  if (missing.length > 0) {
    throw new Error(
      `tables missing: ${missing.join(', ')}. Run the API migrations first (services/api: npm run migration:run).`,
    );
  }
  await client.query('BEGIN');
  try {
    const list = existing.map((t) => `"${t}"`).join(', ');
    await client.query(`TRUNCATE TABLE ${list} RESTART IDENTITY CASCADE`);
    if (opts.restartSequence) await client.query(`ALTER SEQUENCE sync_change_seq RESTART WITH 1`);
    for (const table of TABLE_ORDER) await insertRows(client, table, tables[table]);
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  }
  return countRows(client);
}

export async function countRows(client: pg.ClientBase): Promise<Record<string, number>> {
  const counts: Record<string, number> = {};
  for (const table of TABLE_ORDER) {
    const r = await client.query<{ n: string }>(`SELECT COUNT(*)::text AS n FROM ${table}`);
    counts[table] = Number(r.rows[0]?.n ?? 0);
  }
  return counts;
}

/** Copy of the tables with Clerk ids and photo keys applied for this run. */
export function tablesForRun(s: Snapshot, args: { clerkIds: Map<string, string>; photosUploaded: boolean }): Tables {
  return {
    ...s.tables,
    users: s.tables.users.map((u) => ({ ...u, clerk_user_id: args.clerkIds.get(u.username) ?? u.clerk_user_id })),
    posts: args.photosUploaded ? s.tables.posts : s.tables.posts.map((p) => ({ ...p, photo_key: null })),
  };
}
