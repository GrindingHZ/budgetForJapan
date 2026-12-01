import { INestApplicationContext } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DataSource } from 'typeorm';
import { AppConfig } from '../src/config/app-config';
import { CleanupService } from '../src/jobs/cleanup/cleanup.service';
import { runJob, withAdvisoryLock } from '../src/jobs/job-runner';
import { JobsModule } from '../src/jobs/jobs.module';
import { AccountDeletionService } from '../src/modules/users/account-deletion.service';
import { testEnv } from './helpers/app';

describe('Jobs (TR-JOB-01, spec 13.10)', () => {
  let ctx: INestApplicationContext;
  let ds: DataSource;
  const config = AppConfig.fromEnv(testEnv());

  beforeAll(async () => {
    ctx = await NestFactory.createApplicationContext(JobsModule.register(config), {
      logger: false,
    });
    ds = ctx.get(DataSource);
  });
  afterAll(async () => ctx.close());

  async function user(name: string): Promise<string> {
    const [row] = await ds.query(
      `INSERT INTO users (clerk_user_id, username, display_name, friend_code) VALUES ($1, $2, $3, $4) RETURNING id`,
      [`dev_${name}`, name, name, name.toUpperCase().slice(0, 8).padEnd(8, 'Z')],
    );
    return row.id;
  }

  it('a second start while the lock is held does nothing', async () => {
    let inner: unknown;
    const outer = await withAdvisoryLock(ds, 'test-job', async () => {
      inner = await withAdvisoryLock(ds, 'test-job', async () => 'second');
      return 'first';
    });
    expect(outer).toEqual({ ran: true, result: 'first' });
    expect(inner).toEqual({ ran: false, reason: 'locked' });
    expect(await withAdvisoryLock(ds, 'test-job', async () => 'again')).toEqual({
      ran: true,
      result: 'again',
    });
  });

  it('runJob boots a context, runs under the lock and closes', async () => {
    const outcome = await runJob(
      'account-deletion',
      AccountDeletionService,
      async (s) => (await s.processPending()).length,
      { config },
    );
    expect(outcome).toEqual({ ran: true, result: expect.any(Number) });
  });

  it('cleanup-daily expires requests (7 d join, 30 d friend) and purges the AI cache (30 d)', async () => {
    const a = await user(`joba${Date.now() % 100000}`);
    const b = await user(`jobb${Date.now() % 100000}`);
    const [oldFr] = await ds.query(
      `INSERT INTO friend_requests (from_user_id, to_user_id, created_at) VALUES ($1, $2, now() - interval '31 days') RETURNING id`,
      [a, b],
    );
    const [g] = await ds.query(
      `INSERT INTO groups (name, owner_id, code) VALUES ('G', $1, 'GRP-JQ7X') RETURNING id`,
      [a],
    );
    const [jr] = await ds.query(
      `INSERT INTO join_requests (group_id, user_id, expires_at) VALUES ($1, $2, now() - interval '1 minute') RETURNING id`,
      [g.id, b],
    );
    await ds.query(
      `INSERT INTO ai_category_cache (counterparty_key, type, canonical_id, confidence, model, created_at)
       VALUES ('old shop', 'spent', 'food', 0.9, 'claude-haiku-5-5', now() - interval '31 days'),
              ('new shop', 'spent', 'food', 0.9, 'claude-haiku-5-5', now())`,
    );
    const report = await ctx.get(CleanupService).run();
    expect(report.friendRequestsExpired).toBeGreaterThanOrEqual(1);
    expect(report.joinRequestsExpired).toBeGreaterThanOrEqual(1);
    expect(report.aiCachePurged).toBeGreaterThanOrEqual(1);
    expect(
      (await ds.query(`SELECT status FROM friend_requests WHERE id = $1`, [oldFr.id]))[0].status,
    ).toBe('expired');
    expect(
      (await ds.query(`SELECT status FROM join_requests WHERE id = $1`, [jr.id]))[0].status,
    ).toBe('expired');
    expect(
      await ds.query(
        `SELECT counterparty_key FROM ai_category_cache WHERE counterparty_key IN ('old shop', 'new shop')`,
      ),
    ).toEqual([{ counterparty_key: 'new shop' }]);
  });
});
