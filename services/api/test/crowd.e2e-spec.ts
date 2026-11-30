import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { CrowdDirectoryService } from '../src/modules/suggestions/crowd-directory.service';
import { api, consentedUser, startApp } from './helpers/app';
import { del, paymentData, upsert, uuidv7 } from './helpers/sync';

describe('Crowd directory (BR-CRD, TC-SUG-11)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let crowd: CrowdDirectoryService;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
    crowd = app.get(CrowdDirectoryService);
  });
  afterAll(async () => app.close());

  const push = (as: string, changes: unknown[]) =>
    api(app, as).post('/v1/sync/push').send({ deviceId: 'device-crowd-1', changes }).expect(200);

  it('TC-SUG-11: 5 voters with 4 Food (80%) → picked; then 4 voters → not picked', async () => {
    const key = `zus coffee ${Date.now()}`;
    const voters: { username: string; paymentId: string }[] = [];
    for (let i = 0; i < 5; i++) {
      const { username } = await consentedUser(app, 'cv');
      const paymentId = uuidv7();
      await push(username, [
        upsert(
          'payment',
          paymentId,
          paymentData({ counterpartyKey: key, categoryId: i < 4 ? 'food' : 'groceries' }),
        ),
      ]);
      voters.push({ username, paymentId });
    }
    let r = (await crowd.lookup([{ key, type: 'spent' }])).get(`spent:${key}`);
    expect(r).toMatchObject({ voters: 5, pickedCanonicalId: 'food' });
    // Groceries has 20% (< 30%): no chip.
    expect(r?.chips).toEqual([]);

    // One Food voter deletes their payment → 4 voters (3 Food = 75%) → below 5 voters, no pick.
    await push(voters[0].username, [del('payment', voters[0].paymentId)]);
    r = (await crowd.lookup([{ key, type: 'spent' }])).get(`spent:${key}`);
    expect(r).toMatchObject({ voters: 4, pickedCanonicalId: null });
    expect(r?.chips.map((c) => c.canonicalId)).toEqual(['food']);

    // The directory holds counts only, never user ids (BR-CRD-03).
    const rows = await ds.query(
      `SELECT * FROM crowd_directory WHERE counterparty_key = $1 ORDER BY canonical_id`,
      [key],
    );
    expect(
      rows.map((x: { canonical_id: string; votes: number }) => [x.canonical_id, x.votes]),
    ).toEqual([
      ['food', 3],
      ['groceries', 1],
    ]);
    const votes = await ds.query(`SELECT voter_hash FROM crowd_votes WHERE counterparty_key = $1`, [
      key,
    ]);
    expect(votes).toHaveLength(4);
    for (const v of votes) expect(v.voter_hash).toMatch(/^[0-9a-f]{64}$/);
  });

  it('BR-CRD-01: a user\'s vote is their most used canonical category; custom "Works like" counts', async () => {
    const key = `jaya grocer ${Date.now()}`;
    const { username } = await consentedUser(app, 'cw');
    const custom = uuidv7();
    await push(username, [
      upsert('category', custom, {
        name: 'Pasar',
        type: 'spent',
        bucket: 'needs',
        countsAsIncome: false,
        canonicalId: 'groceries',
        colorHex: '#2E9E5B',
        archived: false,
        sortOrder: 30,
      }),
      upsert(
        'payment',
        uuidv7(),
        paymentData({
          counterpartyKey: key,
          categoryId: 'food',
          paidAt: '2026-11-01T00:00:00.000Z',
        }),
      ),
      upsert(
        'payment',
        uuidv7(),
        paymentData({
          counterpartyKey: key,
          categoryId: custom,
          paidAt: '2026-11-02T00:00:00.000Z',
        }),
      ),
      upsert(
        'payment',
        uuidv7(),
        paymentData({
          counterpartyKey: key,
          categoryId: 'groceries',
          paidAt: '2026-11-03T00:00:00.000Z',
        }),
      ),
    ]);
    const r = (await crowd.lookup([{ key, type: 'spent' }])).get(`spent:${key}`);
    expect(r).toMatchObject({ voters: 1, chips: [{ canonicalId: 'groceries', votes: 1 }] });

    // Unlinking the custom category ("Works like" removed) recomputes the vote: 1 food vs 1 groceries → most recent wins.
    await push(username, [
      upsert(
        'category',
        custom,
        {
          name: 'Pasar',
          type: 'spent',
          bucket: 'needs',
          countsAsIncome: false,
          canonicalId: null,
          colorHex: '#2E9E5B',
          archived: false,
          sortOrder: 30,
        },
        new Date(Date.now() + 1000).toISOString(),
      ),
    ]);
    const r2 = (await crowd.lookup([{ key, type: 'spent' }])).get(`spent:${key}`);
    expect(r2?.chips[0].canonicalId).toBe('groceries');
  });

  it('recomputeVote can run outside a sync transaction', async () => {
    const { id } = await consentedUser(app, 'cx');
    await expect(crowd.recomputeVote(id, 'nobody', 'spent')).resolves.toBeNull();
  });
});
