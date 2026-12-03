import { INestApplication } from '@nestjs/common';
import { api, consentedUser, startApp, uname } from './helpers/app';
import { paymentData, upsert, uuidv7 } from './helpers/sync';

describe('POST /v1/suggestions/lookup (BR-CRD-02)', () => {
  let app: INestApplication;
  let user: string;

  beforeAll(async () => {
    ({ app } = await startApp());
    user = (await consentedUser(app, 'sg')).username;
  });
  afterAll(async () => app.close());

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

  it('a key nobody voted for has crowd null and no AI field', async () => {
    const key = unique('kedai runcit');
    const res = await lookup([{ key, type: 'spent' }]).expect(200);
    expect(res.body).toEqual({ results: [{ key, type: 'spent', crowd: null }] });
  });

  it('TC-SUG-11: crowd pick with 5 voters; chips with shares below that', async () => {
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
    const res = await lookup([
      { key, type: 'spent' },
      { key, type: 'received' },
    ]).expect(200);
    expect(res.body.results[0]).toEqual({
      key,
      type: 'spent',
      crowd: { pickedCanonicalId: 'food', voters: 5, chips: [] },
    });
    expect(res.body.results[1].crowd).toBeNull();
  });
});
