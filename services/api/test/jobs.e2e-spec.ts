import { INestApplicationContext } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DataSource } from 'typeorm';
import { AppConfig } from '../src/config/app-config';
import { CleanupService } from '../src/jobs/cleanup/cleanup.service';
import { withAdvisoryLock } from '../src/jobs/advisory-lock';
import { ACCOUNT_DELETION } from '../src/jobs/job-definitions';
import { runJob } from '../src/jobs/job-runner';
import { JobsModule } from '../src/jobs/jobs.module';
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
    const outcome = await runJob(ACCOUNT_DELETION, { config });
    expect(outcome).toEqual({ ran: true, result: { deleted: expect.any(Number) } });
  });

  it('cleanup-daily expires requests (7 d join, 30 d friend)', async () => {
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
    const report = await ctx.get(CleanupService).run();
    expect(report.friendRequestsExpired).toBeGreaterThanOrEqual(1);
    expect(report.joinRequestsExpired).toBeGreaterThanOrEqual(1);
    expect(
      (await ds.query(`SELECT status FROM friend_requests WHERE id = $1`, [oldFr.id]))[0].status,
    ).toBe('expired');
    expect(
      (await ds.query(`SELECT status FROM join_requests WHERE id = $1`, [jr.id]))[0].status,
    ).toBe('expired');
  });

  it('cleanup-daily drops candidates unseen for 30 days and AI usage older than 7 days (ADR 0025)', async () => {
    const id = (n: string) => n.repeat(64).slice(0, 64);
    await ds.query(
      `INSERT INTO capture_templates (id, app, title, body, is_payment, counterparty_kind, confidence, status, last_seen_at)
       VALUES ($1, 'job.app', '', 'old', false, 'unknown', 0.9, 'candidate', now() - interval '31 days'),
              ($2, 'job.app', '', 'recent', false, 'unknown', 0.9, 'candidate', now() - interval '29 days'),
              ($3, 'job.app', '', 'trusted', false, 'unknown', 0.9, 'trusted', now() - interval '90 days')
       ON CONFLICT DO NOTHING`,
      [id('1'), id('2'), id('3')],
    );
    await ds.query(`INSERT INTO capture_template_seen (template_id, voter_hash) VALUES ($1, 'v')`, [
      id('1'),
    ]);
    await ds.query(
      `INSERT INTO ai_usage (scope, day, count) VALUES ('job-old', current_date - 8, 3), ('job-new', current_date - 6, 3)`,
    );
    const report = await ctx.get(CleanupService).run();
    expect(report.templateCandidatesPurged).toBeGreaterThanOrEqual(1);
    expect(report.aiUsagePurged).toBeGreaterThanOrEqual(1);
    const ids = (await ds.query(`SELECT id FROM capture_templates WHERE app = 'job.app'`)).map(
      (r: { id: string }) => r.id,
    );
    expect(ids.sort()).toEqual([id('2'), id('3')]);
    expect(
      await ds.query(`SELECT 1 FROM capture_template_seen WHERE template_id = $1`, [id('1')]),
    ).toHaveLength(0);
    const scopes = (await ds.query(`SELECT scope FROM ai_usage WHERE scope LIKE 'job-%'`)).map(
      (r: { scope: string }) => r.scope,
    );
    expect(scopes).toEqual(['job-new']);
  });
});
