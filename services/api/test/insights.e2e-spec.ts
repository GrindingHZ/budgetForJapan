import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { INSIGHTS_MONTHLY } from '../src/jobs/job-definitions';
import { runJob } from '../src/jobs/job-runner';
import { InsightsService } from '../src/modules/insights/insights.service';
import { AppConfig } from '../src/config/app-config';
import { api, consentedUser, startApp, uname } from './helpers/app';
import { inbox } from './helpers/social';
import { paymentData, upsert, uuidv7 } from './helpers/sync';

const RAW = 'You have transferred RM 450.00 to ALI BIN ABU. Ref 7781';

describe('Insights (BR-INS, TC-INS-06/07)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let config: AppConfig;
  let insights: InsightsService;

  beforeAll(async () => {
    ({ app, ds, config } = await startApp());
    insights = app.get(InsightsService);
  });
  afterAll(async () => app.close());

  const push = (as: string, changes: unknown[]) =>
    api(app, as).post('/v1/sync/push').send({ deviceId: 'device-ins-1', changes }).expect(200);

  /** A month of payments: salary, food at GrabFood, groceries, a transfer to a person. */
  async function seedMonth(as: string, month: string): Promise<{ grabId: string }> {
    const at = (day: number) => `${month}-${String(day).padStart(2, '0')}T04:00:00.000Z`;
    const grabId = uuidv7();
    await push(as, [
      upsert(
        'payment',
        uuidv7(),
        paymentData({
          type: 'received',
          amount: '5000.00',
          categoryId: 'income',
          counterpartyName: 'Acme Sdn Bhd',
          counterpartyKey: 'acme',
          paidAt: at(1),
        }),
      ),
      upsert(
        'payment',
        grabId,
        paymentData({
          amount: '320.00',
          categoryId: 'food',
          counterpartyName: 'GrabFood',
          counterpartyKey: 'grabfood',
          paidAt: at(10),
        }),
      ),
      upsert('payment', uuidv7(), paymentData({ amount: '210.50', paidAt: at(12) })),
      upsert(
        'payment',
        uuidv7(),
        paymentData({
          amount: '450.00',
          categoryId: 'other',
          counterpartyName: 'ALI BIN ABU',
          counterpartyKey: 'ali bin abu',
          counterpartyClass: 'person',
          rawNotificationText: RAW,
          paidAt: at(14),
        }),
      ),
      // Own transfers never count (BR-BUD-02).
      upsert(
        'payment',
        uuidv7(),
        paymentData({ amount: '999.00', ownTransfer: true, paidAt: at(15) }),
      ),
    ]);
    return { grabId };
  }

  it('dev generate → list → one month with live facts; no raw text or person names', async () => {
    const { username, id } = await consentedUser(app, 'in');
    await seedMonth(username, '2026-08');

    const gen = await api(app, username).post('/v1/dev/insights/2026-08/generate').expect(200);
    expect(gen.body).toEqual({
      month: '2026-08',
      users: 1,
      skipped: 0,
      written: 1,
      ai: 1,
      template: 0,
      failed: 0,
    });
    // "Your August 2026 summary is ready" (spec 7.5).
    expect(await inbox(app, { id })).toEqual([
      {
        type: 'insight_ready',
        body: 'Your August 2026 summary is ready',
        target: { type: 'insight', id: '2026-08' },
      },
    ]);

    const list = await api(app, username).get('/v1/insights').expect(200);
    expect(list.body).toEqual({
      items: [
        {
          month: '2026-08',
          monthLabel: 'August 2026',
          summarySource: 'ai',
          writtenAt: expect.any(String),
        },
      ],
      nextCursor: null,
    });

    const one = await api(app, username).get('/v1/insights/2026-08').expect(200);
    expect(one.body).toMatchObject({
      month: '2026-08',
      monthLabel: 'August 2026',
      summarySource: 'ai',
      changedSinceWritten: false,
    });
    expect(one.body.summary).toContain('August 2026');
    expect(one.body.facts.map((f: { id: string }) => f.id)).toEqual(['F01', 'F04', 'F08', 'F07']);
    expect(one.body.facts[1].text).toBe(
      'Top shops by spending: GrabFood RM 320.00 (1 payment); Jaya Grocer RM 210.50 (1 payment)',
    );
    expect(one.body.facts[0]).not.toHaveProperty('names');
    const text = JSON.stringify(one.body);
    expect(text).not.toContain('ALI BIN ABU');
    expect(text).not.toContain('Ref 7781');
    expect(text).not.toContain('999.00');

    const [stored] = await ds.query(
      `SELECT facts::text AS facts, summary FROM insights WHERE user_id = $1 AND month = '2026-08'`,
      [id],
    );
    expect(stored.facts).not.toContain('ALI BIN ABU');
    expect(stored.summary).not.toContain('ALI');
  });

  it('TC-INS-07: editing a payment of the month recalculates facts; "Written before later changes"', async () => {
    const { username } = await consentedUser(app, 'ie');
    const { grabId } = await seedMonth(username, '2026-08');
    await api(app, username).post('/v1/dev/insights/2026-08/generate').expect(200);
    const before = await api(app, username).get('/v1/insights/2026-08').expect(200);
    expect(before.body.changedSinceWritten).toBe(false);

    await push(username, [
      upsert(
        'payment',
        grabId,
        paymentData({
          amount: '420.00',
          categoryId: 'food',
          counterpartyName: 'GrabFood',
          counterpartyKey: 'grabfood',
          paidAt: '2026-08-10T04:00:00.000Z',
        }),
        new Date(Date.now() + 1000).toISOString(),
      ),
    ]);
    const after = await api(app, username).get('/v1/insights/2026-08').expect(200);
    expect(after.body.changedSinceWritten).toBe(true);
    expect(after.body.summary).toBe(before.body.summary);
    expect(after.body.facts[1].text).toContain('GrabFood RM 420.00');
  });

  it('BR-INS-06: facts written under older fact rules are not "later changes"', async () => {
    const { id, username } = await consentedUser(app, 'ir');
    await seedMonth(username, '2026-08');
    await api(app, username).post('/v1/dev/insights/2026-08/generate').expect(200);
    // As if the fact rules changed after the summary was written.
    await ds.query(
      `UPDATE insights SET facts = facts - 0 WHERE user_id = $1 AND month = '2026-08'`,
      [id],
    );
    const one = await api(app, username).get('/v1/insights/2026-08').expect(200);
    expect(one.body.changedSinceWritten).toBe(false);
  });

  it('F10: the final group rank comes from the leaderboard (Total tab)', async () => {
    const a = await consentedUser(app, 'ra');
    const b = await consentedUser(app, 'rb');
    await seedMonth(a.username, '2026-06');
    await push(b.username, [
      upsert(
        'payment',
        uuidv7(),
        paymentData({ amount: '9000.00', paidAt: '2026-06-03T04:00:00.000Z' }),
      ),
    ]);
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    const code = `GRP-${Array.from({ length: 4 }, () => alphabet[Math.floor(Math.random() * 32)]).join('')}`;
    const [g] = await ds.query(
      `INSERT INTO groups (name, owner_id, code) VALUES ('Makan Kaki', $1, $2) RETURNING id`,
      [a.id, code],
    );
    await ds.query(`INSERT INTO group_members (group_id, user_id) VALUES ($1, $2), ($1, $3)`, [
      g.id,
      a.id,
      b.id,
    ]);
    await api(app, a.username).post('/v1/dev/insights/2026-06/generate').expect(200);
    const one = await api(app, a.username).get('/v1/insights/2026-06').expect(200);
    expect(one.body.facts.find((f: { id: string }) => f.id === 'F10')?.text).toBe(
      'Group leaderboard (Total): rank 1 of 2 in Makan Kaki',
    );
  });

  it('404 without an insight, 400 for a bad month, other users cannot see it', async () => {
    const { username } = await consentedUser(app, 'i4');
    await api(app, username).get('/v1/insights/2026-03').expect(404);
    // Other users have an August insight; this user cannot see theirs (TR-SEC-01).
    await api(app, username).get('/v1/insights/2026-08').expect(404);
    await api(app, username).get('/v1/insights/2026-3').expect(400);
    await api(app, username).post('/v1/dev/insights/2026-13/generate').expect(400);
    const empty = await api(app, username).post('/v1/dev/insights/2026-03/generate').expect(200);
    expect(empty.body).toMatchObject({ users: 0, written: 0 });
    const list = await api(app, username).get('/v1/insights?limit=1').expect(200);
    expect(list.body).toEqual({ items: [], nextCursor: null });
  });

  it("generateMyInsight: replaces the caller's month now, no push; future month 400", async () => {
    const { username, id } = await consentedUser(app, 'gm');
    await seedMonth(username, '2026-05');
    const first = await api(app, username).post('/v1/insights/2026-05/generate').expect(200);
    expect(first.body).toEqual({
      month: '2026-05',
      users: 1,
      skipped: 0,
      written: 1,
      ai: 1,
      template: 0,
      failed: 0,
    });
    const before = await api(app, username).get('/v1/insights/2026-05').expect(200);
    await api(app, username).post('/v1/insights/2026-05/generate').expect(200);
    const after = await api(app, username).get('/v1/insights/2026-05').expect(200);
    expect(after.body.summarySource).toBe('ai');
    expect(new Date(after.body.writtenAt).getTime()).toBeGreaterThanOrEqual(
      new Date(before.body.writtenAt).getTime(),
    );
    const rows = await ds.query(
      `SELECT COUNT(*)::int AS n FROM insights WHERE user_id = $1 AND month = '2026-05'`,
      [id],
    );
    expect(rows[0].n).toBe(1);
    expect(await inbox(app, { id })).toEqual([]);

    const empty = await api(app, username).post('/v1/insights/2026-02/generate').expect(200);
    expect(empty.body).toMatchObject({ users: 0, written: 0 });
    const future = await api(app, username).post('/v1/insights/2099-01/generate').expect(400);
    expect(future.body.error.code).toBe('VALIDATION_FAILED');
    await api(app, username).post('/v1/insights/2026-13/generate').expect(400);
  });

  it('generateMyInsight: consent required; 15 calls per hour per user, then 429', async () => {
    const noConsent = await api(app, uname('gn')).post('/v1/insights/2026-02/generate').expect(403);
    expect(noConsent.body.error.code).toBe('CONSENT_REQUIRED');

    const { username } = await consentedUser(app, 'gt');
    for (let i = 0; i < 15; i += 1) {
      await api(app, username).post('/v1/insights/2026-02/generate').expect(200);
    }
    const limited = await api(app, username).post('/v1/insights/2026-02/generate').expect(429);
    expect(limited.body.error.code).toBe('RATE_LIMITED');
    // Per user: someone else is not limited.
    const other = await consentedUser(app, 'go');
    await api(app, other.username).post('/v1/insights/2026-02/generate').expect(200);
  });

  it('TC-INS-06: running the job twice for one month stores one insight per user', async () => {
    const a = await consentedUser(app, 'ja');
    const b = await consentedUser(app, 'jb');
    await seedMonth(a.username, '2026-07');
    await seedMonth(b.username, '2026-07');

    const first = await runJob(
      { ...INSIGHTS_MONTHLY, run: (s) => s.generateForMonth('2026-07') },
      { config },
    );
    expect(first).toEqual({
      ran: true,
      result: expect.objectContaining({ month: '2026-07', written: expect.any(Number) }),
    });
    const firstRows = await ds.query(
      `SELECT user_id, summary, created_at FROM insights WHERE user_id = ANY($1::uuid[]) AND month = '2026-07' ORDER BY user_id`,
      [[a.id, b.id]],
    );
    expect(firstRows).toHaveLength(2);

    const second = await insights.generateForMonth('2026-07');
    expect(second.written).toBe(0);
    expect(second.skipped).toBe(second.users);
    const rows = await ds.query(
      `SELECT user_id, COUNT(*)::int AS n FROM insights WHERE month = '2026-07' GROUP BY user_id`,
    );
    for (const r of rows) expect(r.n).toBe(1);
    const again = await ds.query(
      `SELECT user_id, summary, created_at FROM insights WHERE user_id = ANY($1::uuid[]) AND month = '2026-07' ORDER BY user_id`,
      [[a.id, b.id]],
    );
    expect(again).toEqual(firstRows);
  });
});
