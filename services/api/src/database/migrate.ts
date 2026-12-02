import { DataSource } from 'typeorm';
import { databaseUrlFromEnv } from '../config/env.schema';
import { advisoryLockKey } from '../jobs/job-lock.rules';
import { buildDataSourceOptions } from './data-source.options';

/**
 * `node dist/database/migrate.js`: runs pending migrations; `start:prod` calls it before the API
 * starts. Instances starting together wait on one advisory lock instead of racing.
 */
export async function runMigrations(databaseUrl: string): Promise<string[]> {
  const ds = new DataSource(buildDataSourceOptions(databaseUrl));
  await ds.initialize();
  const lock = ds.createQueryRunner();
  const key = advisoryLockKey('migrations');
  try {
    await lock.query('SELECT pg_advisory_lock($1::bigint)', [key]);
    const applied = await ds.runMigrations({ transaction: 'each' });
    await lock.query('SELECT pg_advisory_unlock($1::bigint)', [key]);
    return applied.map((m) => m.name);
  } finally {
    await lock.release();
    await ds.destroy();
  }
}

if (require.main === module) {
  let url: string;
  try {
    url = databaseUrlFromEnv();
  } catch (err) {
    console.error(err instanceof Error ? err.message : err);
    process.exit(1);
  }
  runMigrations(url)
    .then((names) => {
      console.log(JSON.stringify({ msg: 'migrations applied', names }));
      process.exit(0);
    })
    .catch((err: unknown) => {
      console.error(err);
      process.exit(1);
    });
}
