import { DataSource } from 'typeorm';
import { databaseUrlFromEnv } from '../config/env.schema';
import { buildDataSourceOptions } from './data-source.options';

/** `node dist/database/migrate.js`: runs pending migrations (one-off ECS task on deploy). */
export async function runMigrations(databaseUrl: string): Promise<string[]> {
  const ds = new DataSource(buildDataSourceOptions(databaseUrl));
  await ds.initialize();
  try {
    const applied = await ds.runMigrations({ transaction: 'each' });
    return applied.map((m) => m.name);
  } finally {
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
