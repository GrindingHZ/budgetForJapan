import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { CATEGORY_GUESSER, CategoryGuesser } from '../src/modules/ai/ai.types';
import { api, consentedUser, startApp, uname } from './helpers/app';
import { paymentData, upsert, uuidv7 } from './helpers/sync';

describe('POST /v1/suggestions/lookup (BR-CRD-02, BR-AIG-01..05)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let guesser: CategoryGuesser;
  let user: string;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
    guesser = app.get<CategoryGuesser>(CATEGORY_GUESSER);
    user = (await consentedUser(app, 'sg')).username;
  });
  afterAll(async () => {
    // The cache is shared by every suite; leave it as we found it.
    await ds.query(`DELETE FROM ai_category_cache WHERE model IN ('fake', 'test')`);
    await app.close();
  });
  afterEach(() => jest.restoreAllMocks());

  const lookup = (items: unknown[], as = user) =>
    api(app, as).post('/v1/suggestions/lookup').send({ items });
  const unique = (base: string) => `${base} ${Date.now()}${Math.floor(Math.random() * 1000)}`;

  it('validates: consent, ≤ 50 items, key shape and type', async () => {
    await api(app, uname('nc'))
      .post('/v1/suggestions/lookup')
      .send({ items: [{ key: 'a', type: 'spent' }] })
      .expect(403)
      .expect((r) => expect(r.body.error.code).toBe('CONSENT_REQUIRED'));
    const many = Array.from({ length: 51 }, (_, i) => ({ key: `shop ${i}`, type: 'spent' }));
    await lookup(many).expect(400);
    await lookup([]).expect(400);
    await lookup([{ key: 'Jaya Grocer', type: 'spent' }]).expect(400);
    await lookup([{ key: 'jaya  grocer', type: 'spent' }]).expect(400);
    await lookup([{ key: 'jaya grocer', type: 'both' }]).expect(400);
    await lookup([{ key: 'jaya grocer', type: 'spent', class: 'business' }]).expect(400);
    await lookup(many.slice(0, 50)).expect(200);
  });

  it('BR-AIG: the fake AI gives a "Suggested" chip and caches it; a cache hit costs no AI call', async () => {
    const spy = jest.spyOn(guesser, 'guess');
    const key = 'kedai runcit ah seng';
    await ds.query(`DELETE FROM ai_category_cache WHERE counterparty_key = $1`, [key]);
    const res = await lookup([{ key, type: 'spent' }]).expect(200);
    expect(res.body).toEqual({
      results: [
        { key, type: 'spent', crowd: null, ai: { canonicalId: 'groceries', confidence: 0.62 } },
      ],
    });
    expect(spy).toHaveBeenCalledTimes(1);
    const [row] = await ds.query(
      `SELECT canonical_id, confidence::text AS confidence, model FROM ai_category_cache
        WHERE counterparty_key = $1 AND type = 'spent'`,
      [key],
    );
    expect(row).toEqual({ canonical_id: 'groceries', confidence: '0.620', model: 'fake' });

    spy.mockClear();
    const again = await lookup([{ key, type: 'spent' }]).expect(200);
    expect(again.body.results[0].ai).toEqual({ canonicalId: 'groceries', confidence: 0.62 });
    expect(spy).not.toHaveBeenCalled();

    // Expired after 30 days (BR-AIG-05): asked again.
    await ds.query(
      `UPDATE ai_category_cache SET created_at = now() - interval '31 days' WHERE counterparty_key = $1`,
      [key],
    );
    await lookup([{ key, type: 'spent' }]).expect(200);
    expect(spy).toHaveBeenCalledTimes(1);
  });

  it('TC-SUG-15: an unsent key is dropped; keys missing from the answer get no chip and are not cached', async () => {
    const sent = unique('kopi sent');
    const missing = unique('kopi missing');
    jest.spyOn(guesser, 'guess').mockResolvedValue({
      model: 'test',
      results: [
        { key: sent, categoryId: 'food', confidence: 0.8 },
        { key: 'never sent', categoryId: 'food', confidence: 0.99 },
      ],
    });
    const res = await lookup([
      { key: sent, type: 'spent' },
      { key: missing, type: 'spent' },
    ]).expect(200);
    expect(res.body.results.map((r: { ai: unknown }) => r.ai)).toEqual([
      { canonicalId: 'food', confidence: 0.8 },
      null,
    ]);
    const rows = await ds.query(
      `SELECT counterparty_key FROM ai_category_cache WHERE counterparty_key = ANY($1::text[])`,
      [[sent, missing, 'never sent']],
    );
    expect(rows.map((r: { counterparty_key: string }) => r.counterparty_key)).toEqual([sent]);
  });

  it('TC-SUG-14: 0.49 → no chip (cached), 0.50 → chip; AI failure → ai null, still 200', async () => {
    const low = unique('low shop');
    const half = unique('half shop');
    jest.spyOn(guesser, 'guess').mockResolvedValueOnce({
      model: 'test',
      results: [
        { key: low, categoryId: 'shopping', confidence: 0.49 },
        { key: half, categoryId: 'shopping', confidence: 0.5 },
      ],
    });
    const res = await lookup([
      { key: low, type: 'spent' },
      { key: half, type: 'spent' },
    ]).expect(200);
    expect(res.body.results.map((r: { ai: unknown }) => r.ai)).toEqual([
      null,
      { canonicalId: 'shopping', confidence: 0.5 },
    ]);
    const spy = jest.spyOn(guesser, 'guess');
    spy.mockRejectedValueOnce(new Error('must not escape')).mockResolvedValueOnce(null);
    for (let i = 0; i < 2; i++) {
      const failed = await lookup([{ key: unique('down'), type: 'spent' }]).expect(200);
      expect(failed.body.results[0].ai).toBeNull();
    }
  });

  it('TC-SUG-11: crowd pick with 5 voters (no AI call); chips with shares below that', async () => {
    const key = unique('zus coffee');
    for (let i = 0; i < 5; i++) {
      const { username } = await consentedUser(app, 'sv');
      await api(app, username)
        .post('/v1/sync/push')
        .send({
          deviceId: 'device-sugg-1',
          changes: [
            upsert(
              'payment',
              uuidv7(),
              paymentData({ counterpartyKey: key, categoryId: i < 4 ? 'food' : 'groceries' }),
            ),
          ],
        })
        .expect(200);
    }
    const spy = jest.spyOn(guesser, 'guess');
    const res = await lookup([
      { key, type: 'spent' },
      { key, type: 'received' },
    ]).expect(200);
    expect(res.body.results[0]).toEqual({
      key,
      type: 'spent',
      crowd: { pickedCanonicalId: 'food', voters: 5, chips: [] },
      ai: null,
    });
    expect(res.body.results[1].crowd).toBeNull();
    // Only the Received key (crowd picked nothing) went to the AI.
    expect(spy).toHaveBeenCalledTimes(1);
    expect(spy).toHaveBeenCalledWith('received', [key]);
  });
});
