import { Client } from 'pg';
import { DataSource } from 'typeorm';
import { PostgresDriver } from 'typeorm/driver/postgres/PostgresDriver';
import { buildDataSourceOptions } from '../data-source.options';

/** The pg pool config TypeORM would build for DATABASE_URL, captured without connecting. */
async function poolConfigFor(url: string): Promise<Record<string, unknown>> {
  const driver = new DataSource(buildDataSourceOptions(url)).driver as PostgresDriver;
  let captured: Record<string, unknown> = {};
  driver.postgres = {
    Pool: class {
      constructor(options: Record<string, unknown>) {
        captured = options;
      }
      on() {}
      connect(cb: (err: Error) => void) {
        cb(new Error('not connecting in a unit test'));
      }
    },
  };
  await expect(driver.connect()).rejects.toThrow('not connecting');
  return captured;
}

describe('data source options', () => {
  it('passes DATABASE_URL to node-postgres, so ?sslmode=no-verify gives TLS without CA checks', async () => {
    const url =
      'postgresql://postgres.abcd:pw@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres?sslmode=no-verify';
    const config = await poolConfigFor(url);
    expect(config.connectionString).toBe(url);
    const params = (new Client(config) as unknown as { connectionParameters: { ssl: unknown } })
      .connectionParameters;
    expect(params.ssl).toEqual({ rejectUnauthorized: false });
  });

  it('local URLs without sslmode stay plain', async () => {
    const config = await poolConfigFor('postgres://bolui:bolui@localhost:5433/bolui');
    const params = (new Client(config) as unknown as { connectionParameters: { ssl: unknown } })
      .connectionParameters;
    expect(params.ssl).toBe(false);
  });
});
