import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { api, startApp } from './helpers/app';

describe('smoke', () => {
  let app: INestApplication;
  let ds: DataSource;
  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterAll(async () => app.close());

  it('GET /health is public and checks the DB', async () => {
    const res = await api(app).get('/health').expect(200);
    expect(res.body).toEqual({ status: 'ok', db: 'ok' });
  });

  it('GET /v1/me creates a dev user', async () => {
    const res = await api(app, 'smokeuser').get('/v1/me').expect(200);
    expect(res.body.username).toBe('smokeuser');
  });

  it('row level security hides every table from roles that do not own it (Supabase Data API)', async () => {
    await api(app, 'smokerls').get('/v1/me').expect(200);
    const qr = ds.createQueryRunner();
    try {
      await qr.query(`CREATE ROLE rls_probe NOLOGIN`);
      await qr.query(`GRANT SELECT ON ALL TABLES IN SCHEMA public TO rls_probe`);
      const tables: { tablename: string; rowsecurity: boolean }[] = await qr.query(
        `SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname = 'public'`,
      );
      expect(tables.filter((t) => !t.rowsecurity)).toEqual([]);
      await qr.query(`SET ROLE rls_probe`);
      expect(await qr.query(`SELECT count(*)::int AS n FROM users`)).toEqual([{ n: 0 }]);
    } finally {
      await qr.query(`RESET ROLE`);
      await qr.query(`REVOKE ALL ON ALL TABLES IN SCHEMA public FROM rls_probe`);
      await qr.query(`DROP ROLE rls_probe`);
      await qr.release();
    }
  });
});
