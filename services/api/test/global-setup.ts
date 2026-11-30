import { PostgreSqlContainer, StartedPostgreSqlContainer } from '@testcontainers/postgresql';
import { runMigrations } from '../src/database/migrate';

declare global {
  var __PG_CONTAINER__: StartedPostgreSqlContainer | undefined;
}

export default async function globalSetup(): Promise<void> {
  const container = await new PostgreSqlContainer('postgres:16-alpine')
    .withDatabase('bolui_test')
    .withUsername('bolui')
    .withPassword('bolui')
    .start();
  globalThis.__PG_CONTAINER__ = container;
  process.env.E2E_DATABASE_URL = container.getConnectionUri();
  await runMigrations(container.getConnectionUri());
}
