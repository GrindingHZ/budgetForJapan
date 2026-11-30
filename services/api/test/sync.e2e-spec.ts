import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { CleanupService } from '../src/jobs/cleanup/cleanup.service';
import { CrowdDirectoryService } from '../src/modules/suggestions/crowd-directory.service';
import { SyncService } from '../src/modules/sync/sync.service';
import { api, consentedUser, seenResponses, startApp } from './helpers/app';
import { del, paymentData, upsert, uuidv7 } from './helpers/sync';
import { JobsModule } from '../src/jobs/jobs.module';
import { NestFactory } from '@nestjs/core';
import { AppConfig } from '../src/config/app-config';

const DEVICE_A = '0193f6b2-aaaa-7000-8000-000000000001';
const DEVICE_B = '0193f6b2-bbbb-7000-8000-000000000002';

describe('Sync (spec 13.6)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let config: AppConfig;

  beforeAll(async () => {
    ({ app, ds, config } = await startApp());
  });
  afterAll(async () => app.close());

  const push = (as: string, changes: unknown[], deviceId = DEVICE_A) =>
    api(app, as).post('/v1/sync/push').send({ deviceId, changes }).expect(200);
  const pull = (as: string, since?: string, limit?: number) => {
    const q = new URLSearchParams();
    if (since !== undefined) q.set('since', since);
    if (limit !== undefined) q.set('limit', String(limit));
    return api(app, as).get(`/v1/sync/pull?${q.toString()}`).expect(200);
  };

  it('pushes a payment and pulls it back (with default categories)', async () => {
    const { username } = await consentedUser(app, 'syn');
    const id = uuidv7();
    const res = await push(username, [upsert('payment', id, paymentData())]);
    expect(res.body.results).toEqual([
      { id, entity: 'payment', status: 'applied', serverVersion: 1 },
    ]);

    const p = await pull(username);
    const payment = p.body.changes.find((c: { entity: string }) => c.entity === 'payment');
    expect(payment).toMatchObject({
      id,
      version: 1,
      deletedAt: null,
      data: { amount: '12.50', categoryId: 'groceries' },
    });
    expect(p.body.changes.filter((c: { entity: string }) => c.entity === 'category')).toHaveLength(
      17,
    );
    expect(p.body).toMatchObject({ hasMore: false, fullResync: false });
    expect(p.body.nextCursor).toBe(p.body.changes[p.body.changes.length - 1].changeSeq);

    const again = await pull(username, p.body.nextCursor);
    expect(again.body).toEqual({
      changes: [],
      nextCursor: p.body.nextCursor,
      hasMore: false,
      fullResync: false,
    });
  });

  it('TC-SYN-02: pushing the same change twice is idempotent; one row', async () => {
    const { username, id: userId } = await consentedUser(app, 'idem');
    const id = uuidv7();
    const change = upsert('payment', id, paymentData(), '2026-11-30T04:12:09.120Z');
    const first = await push(username, [change]);
    const second = await push(username, [change]);
    expect(first.body.results[0]).toMatchObject({ status: 'applied', serverVersion: 1 });
    expect(second.body.results[0]).toMatchObject({ status: 'applied', serverVersion: 1 });
    const rows = await ds.query(`SELECT version FROM payments WHERE id = $1 AND user_id = $2`, [
      id,
      userId,
    ]);
    expect(rows).toEqual([{ version: 1 }]);
  });

  it("TC-SYN-03: A edits at t1, B at t2 > t1, A pushes last → A gets stale with B's edit", async () => {
    const { username } = await consentedUser(app, 'lww');
    const id = uuidv7();
    await push(
      username,
      [upsert('payment', id, paymentData(), '2026-11-30T05:00:00.000Z')],
      DEVICE_A,
    );
    const b = await push(
      username,
      [
        upsert(
          'payment',
          id,
          paymentData({ note: 'from B', amount: '13.00' }),
          '2026-11-30T05:02:00.000Z',
        ),
      ],
      DEVICE_B,
    );
    expect(b.body.results[0]).toMatchObject({ status: 'applied', serverVersion: 2 });
    const a = await push(
      username,
      [upsert('payment', id, paymentData({ note: 'from A' }), '2026-11-30T05:01:00.000Z')],
      DEVICE_A,
    );
    expect(a.body.results[0]).toMatchObject({ status: 'stale', serverVersion: 2 });
    expect(a.body.results[0].record).toMatchObject({
      entity: 'payment',
      id,
      updatedAt: '2026-11-30T05:02:00.000Z',
      data: { note: 'from B', amount: '13.00' },
    });
  });

  it('TC-SYN-04: equal updatedAt on different devices → the higher deviceId wins', async () => {
    const { username } = await consentedUser(app, 'tie');
    const id = uuidv7();
    const t = '2026-11-30T06:00:00.000Z';
    await push(username, [upsert('payment', id, paymentData({ note: 'B' }), t)], DEVICE_B);
    const lower = await push(
      username,
      [upsert('payment', id, paymentData({ note: 'A' }), t)],
      DEVICE_A,
    );
    expect(lower.body.results[0].status).toBe('stale');
    expect(lower.body.results[0].record.data.note).toBe('B');

    const id2 = uuidv7();
    await push(username, [upsert('payment', id2, paymentData({ note: 'A' }), t)], DEVICE_A);
    const higher = await push(
      username,
      [upsert('payment', id2, paymentData({ note: 'B' }), t)],
      DEVICE_B,
    );
    expect(higher.body.results[0]).toMatchObject({ status: 'applied', serverVersion: 2 });
  });

  it('TC-SYN-05: updatedAt 1 hour in the future is clamped to server time', async () => {
    const { username, id: userId } = await consentedUser(app, 'clamp');
    const id = uuidv7();
    const future = new Date(Date.now() + 60 * 60 * 1000).toISOString();
    const before = Date.now();
    await push(username, [upsert('payment', id, paymentData(), future)]);
    const [row] = await ds.query(
      `SELECT client_updated_at FROM payments WHERE id = $1 AND user_id = $2`,
      [id, userId],
    );
    const stored = new Date(row.client_updated_at).getTime();
    expect(stored).toBeGreaterThanOrEqual(before - 1000);
    expect(stored).toBeLessThanOrEqual(Date.now() + 1000);
    // A normal later edit (now + 1 min) still wins over the clamped value.
    const next = await push(username, [
      upsert(
        'payment',
        id,
        paymentData({ note: 'x' }),
        new Date(Date.now() + 60_000).toISOString(),
      ),
    ]);
    expect(next.body.results[0].status).toBe('applied');
  });

  it('TC-SYN-07: 1,200 changes are pulled in 3 pages and the cursor advances', async () => {
    const { username } = await consentedUser(app, 'bulk');
    const base = await pull(username);
    const start = base.body.nextCursor;
    for (let batch = 0; batch < 6; batch++) {
      const changes = Array.from({ length: 200 }, () => upsert('payment', uuidv7(), paymentData()));
      const res = await push(username, changes);
      expect(res.body.results.every((r: { status: string }) => r.status === 'applied')).toBe(true);
    }
    const pages: number[] = [];
    let cursor = start;
    let hasMore = true;
    const ids = new Set<string>();
    while (hasMore) {
      const res = await pull(username, cursor, 500);
      pages.push(res.body.changes.length);
      for (const c of res.body.changes) ids.add(c.id);
      expect(BigInt(res.body.nextCursor)).toBeGreaterThan(BigInt(cursor));
      cursor = res.body.nextCursor;
      hasMore = res.body.hasMore;
    }
    expect(pages).toEqual([500, 500, 200]);
    expect(ids.size).toBe(1200);
  });

  it('TC-SYN-10: a payment with an unknown category id is rejected; the rest of the push applies', async () => {
    const { username, id: userId } = await consentedUser(app, 'badcat');
    const bad = uuidv7();
    const good = uuidv7();
    const wrongType = uuidv7();
    const res = await push(username, [
      upsert('payment', bad, paymentData({ categoryId: 'no_such_category' })),
      upsert('payment', good, paymentData()),
      upsert('payment', wrongType, paymentData({ categoryId: 'salary' })),
    ]);
    expect(res.body.results[0]).toMatchObject({
      id: bad,
      status: 'rejected',
      error: { code: 'VALIDATION_FAILED' },
    });
    expect(res.body.results[1]).toMatchObject({ id: good, status: 'applied' });
    expect(res.body.results[2]).toMatchObject({ id: wrongType, status: 'rejected' });
    const rows = await ds.query(`SELECT id FROM payments WHERE user_id = $1`, [userId]);
    expect(rows.map((r: { id: string }) => r.id)).toEqual([good]);
  });

  it('TR-SYN-12: amount, currency, raw text and name limits are validated', async () => {
    const { username } = await consentedUser(app, 'val');
    const cases = [
      paymentData({ amount: '0.00' }),
      paymentData({ amount: '12.5' }),
      paymentData({ amount: 12.5 }),
      paymentData({ currency: 'USD' }),
      paymentData({ rawNotificationText: 'x'.repeat(4001) }),
      paymentData({ counterpartyName: 'x'.repeat(121) }),
      paymentData({ type: 'both' }),
    ];
    const res = await push(
      username,
      cases.map((d) => upsert('payment', uuidv7(), d)),
    );
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual(
      Array(cases.length).fill('rejected'),
    );
    const ok = await push(username, [
      upsert(
        'payment',
        uuidv7(),
        paymentData({ rawNotificationText: 'x'.repeat(4000), counterpartyName: 'x'.repeat(120) }),
      ),
    ]);
    expect(ok.body.results[0].status).toBe('applied');
  });

  it('a custom category pushed first can be used by a later payment in the same push', async () => {
    const { username } = await consentedUser(app, 'cust');
    const catId = uuidv7();
    const res = await push(username, [
      upsert('category', catId, {
        name: 'Kopi',
        type: 'spent',
        bucket: 'wants',
        countsAsIncome: false,
        canonicalId: 'food',
        colorHex: '#E5483B',
        archived: false,
        sortOrder: 20,
      }),
      upsert('payment', uuidv7(), paymentData({ categoryId: catId })),
      upsert('category', 'food', {
        name: 'Makan',
        type: 'received',
        bucket: null,
        countsAsIncome: true,
        canonicalId: null,
        colorHex: '#E5483B',
        archived: false,
        sortOrder: 0,
      }),
      del('category', 'groceries'),
    ]);
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual([
      'applied',
      'applied',
      'rejected',
      'rejected',
    ]);
  });

  it('plan_targets, my_account and counterparty_override sync; plan must add up to 100', async () => {
    const { username } = await consentedUser(app, 'misc');
    const acct = uuidv7();
    const res = await push(username, [
      upsert('plan_targets', 'plan', { needsPct: 50, wantsPct: 30, savingsPct: 20 }),
      upsert(
        'plan_targets',
        'plan',
        { needsPct: 50, wantsPct: 30, savingsPct: 30 },
        new Date(Date.now() + 1000).toISOString(),
      ),
      upsert('my_account', acct, { counterpartyKey: 'tng ewallet', label: 'TNG EWALLET' }),
      upsert('counterparty_override', 'ali bin abu', { class: 'person' }),
      upsert('counterparty_override', 'zus coffee', {
        counterpartyKey: 'other',
        class: 'business',
      }),
    ]);
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual([
      'applied',
      'rejected',
      'applied',
      'applied',
      'rejected',
    ]);
    const p = await pull(username);
    const entities = p.body.changes.map(
      (c: { entity: string; id: string }) => `${c.entity}:${c.id}`,
    );
    expect(entities).toEqual(
      expect.arrayContaining([
        'plan_targets:plan',
        `my_account:${acct}`,
        'counterparty_override:ali bin abu',
      ]),
    );
  });

  it('deletes are tombstones; a delete of an unknown id is applied with nothing stored', async () => {
    const { username } = await consentedUser(app, 'tomb');
    const id = uuidv7();
    await push(username, [upsert('payment', id, paymentData(), '2026-11-30T07:00:00.000Z')]);
    const before = await pull(username);
    const d = await push(username, [
      del('payment', id, '2026-11-30T07:05:00.000Z'),
      del('payment', uuidv7()),
    ]);
    expect(d.body.results[0]).toMatchObject({ status: 'applied', serverVersion: 2 });
    expect(d.body.results[1]).toMatchObject({ status: 'applied', serverVersion: null });
    const after = await pull(username, before.body.nextCursor);
    expect(after.body.changes).toHaveLength(1);
    expect(after.body.changes[0]).toMatchObject({
      id,
      deletedAt: '2026-11-30T07:05:00.000Z',
      version: 2,
    });
    // An older upsert cannot resurrect it.
    const old = await push(username, [
      upsert('payment', id, paymentData(), '2026-11-30T07:01:00.000Z'),
    ]);
    expect(old.body.results[0].status).toBe('stale');
  });

  it('TC-SYN-11: a cursor older than the tombstone window gets fullResync', async () => {
    const { username, id: userId } = await consentedUser(app, 'resync');
    const keep = uuidv7();
    const gone = uuidv7();
    await push(username, [
      upsert('payment', keep, paymentData()),
      upsert('payment', gone, paymentData()),
    ]);
    const oldCursor = (await pull(username)).body.nextCursor;
    await push(username, [del('payment', gone)]);
    await ds.query(`UPDATE payments SET deleted_at = now() - interval '91 days' WHERE id = $1`, [
      gone,
    ]);

    await app.get(SyncService).purgeTombstones();
    expect(await ds.query(`SELECT 1 FROM payments WHERE id = $1`, [gone])).toHaveLength(0);

    const stale = await pull(username, oldCursor);
    expect(stale.body).toEqual({ changes: [], nextCursor: '0', hasMore: false, fullResync: true });
    const full = await pull(username);
    expect(full.body.fullResync).toBe(false);
    expect(full.body.changes.map((c: { id: string }) => c.id)).toContain(keep);
    const fresh = await pull(username, full.body.nextCursor);
    expect(fresh.body.fullResync).toBe(false);
    expect(fresh.body.changes).toEqual([]);

    // A paged full re-pull (cursors below the watermark) is never told to restart.
    let cursor: string | undefined;
    let pages = 0;
    let hasMore = true;
    while (hasMore) {
      const page = await pull(username, cursor, 5);
      expect(page.body.fullResync).toBe(false);
      cursor = page.body.nextCursor;
      hasMore = page.body.hasMore;
      pages++;
    }
    expect(pages).toBeGreaterThan(3);
    const [w] = await ds.query(
      `SELECT purged_through_seq FROM sync_watermarks WHERE user_id = $1`,
      [userId],
    );
    expect(w).toBeDefined();
  });

  it('TC-SYN-11: the cleanup-daily job purges tombstones too', async () => {
    const jobs = await NestFactory.createApplicationContext(JobsModule.register(config), {
      logger: false,
    });
    const { username } = await consentedUser(app, 'jobt');
    const id = uuidv7();
    await push(username, [upsert('payment', id, paymentData())]);
    await push(username, [del('payment', id)]);
    await ds.query(`UPDATE payments SET deleted_at = now() - interval '100 days' WHERE id = $1`, [
      id,
    ]);
    const report = await jobs.get(CleanupService).run();
    expect(report.tombstonesPurged.payments).toBeGreaterThanOrEqual(1);
    await jobs.close();
  });

  it("TC-SEC-01 / ID_CONFLICT: user A cannot read or overwrite user B's payment", async () => {
    const a = await consentedUser(app, 'seca');
    const b = await consentedUser(app, 'secb');
    const id = uuidv7();
    await push(b.username, [upsert('payment', id, paymentData({ note: 'B private' }))]);
    const hijack = await push(a.username, [
      upsert(
        'payment',
        id,
        paymentData({ note: 'A' }),
        new Date(Date.now() + 60_000).toISOString(),
      ),
    ]);
    expect(hijack.body.results[0]).toMatchObject({
      status: 'rejected',
      error: { code: 'ID_CONFLICT' },
    });
    expect(hijack.body.results[0].record ?? null).toBeNull();
    const delAttempt = await push(a.username, [
      del('payment', id, new Date(Date.now() + 60_000).toISOString()),
    ]);
    expect(delAttempt.body.results[0].error.code).toBe('ID_CONFLICT');
    const aPull = await pull(a.username);
    expect(aPull.body.changes.map((c: { id: string }) => c.id)).not.toContain(id);
    const [row] = await ds.query(`SELECT note, deleted_at FROM payments WHERE id = $1`, [id]);
    expect(row).toEqual({ note: 'B private', deleted_at: null });
  });

  it('TR-SYN-14: business payments vote in the crowd directory; a key change moves the vote', async () => {
    const { username } = await consentedUser(app, 'crowd');
    const key = `kedai test ${Date.now()}`;
    const id = uuidv7();
    await push(username, [
      upsert(
        'payment',
        id,
        paymentData({ counterpartyKey: key, categoryId: 'food' }),
        '2026-11-30T08:00:00.000Z',
      ),
    ]);
    const crowd = app.get(CrowdDirectoryService);
    let result = await crowd.lookup([{ key, type: 'spent' }]);
    expect(result.get(`spent:${key}`)).toMatchObject({
      voters: 1,
      chips: [{ canonicalId: 'food', votes: 1 }],
    });

    const newKey = `${key} moved`;
    await push(username, [
      upsert(
        'payment',
        id,
        paymentData({ counterpartyKey: newKey, categoryId: 'food' }),
        '2026-11-30T08:01:00.000Z',
      ),
    ]);
    result = await crowd.lookup([
      { key, type: 'spent' },
      { key: newKey, type: 'spent' },
    ]);
    expect(result.get(`spent:${key}`)?.voters).toBe(0);
    expect(result.get(`spent:${newKey}`)?.voters).toBe(1);

    // Person payments and own transfers never vote (BR-KEY-03, BR-CRD-01).
    const personKey = `ali bin abu ${Date.now()}`;
    await push(username, [
      upsert(
        'payment',
        uuidv7(),
        paymentData({
          counterpartyKey: personKey,
          counterpartyClass: 'person',
          categoryId: 'food',
        }),
      ),
      upsert(
        'payment',
        uuidv7(),
        paymentData({ counterpartyKey: `${key} own`, ownTransfer: true, categoryId: 'food' }),
      ),
    ]);
    result = await crowd.lookup([
      { key: personKey, type: 'spent' },
      { key: `${key} own`, type: 'spent' },
    ]);
    expect(result.get(`spent:${personKey}`)?.voters).toBe(0);
    expect(result.get(`spent:${key} own`)?.voters).toBe(0);

    // Deleting the payment removes the vote.
    await push(username, [del('payment', id, '2026-11-30T08:02:00.000Z')]);
    result = await crowd.lookup([{ key: newKey, type: 'spent' }]);
    expect(result.get(`spent:${newKey}`)?.voters).toBe(0);
    const votes = await ds.query(`SELECT * FROM crowd_votes WHERE counterparty_key = $1`, [newKey]);
    expect(votes).toHaveLength(0);
  });

  it("TC-SYN-12: raw notification text is in the owner's pull and in no other response", async () => {
    const owner = await consentedUser(app, 'raw');
    const marker = `RAWMARKER-${Date.now()}`;
    await push(owner.username, [
      upsert('payment', uuidv7(), paymentData({ rawNotificationText: `SPENT RM 1.00 ${marker}` })),
    ]);
    const other = await consentedUser(app, 'rawo');
    await pull(other.username);
    await api(app, other.username).get('/v1/me').expect(200);
    await api(app, other.username).get(`/v1/users/search?username=${owner.username}`).expect(200);
    const ownerPull = await pull(owner.username);
    expect(JSON.stringify(ownerPull.body)).toContain(marker);
    const leaks = seenResponses.filter((r) => r.body.includes(marker) && r.as !== owner.username);
    expect(leaks).toEqual([]);
  });
});
