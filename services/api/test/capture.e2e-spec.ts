import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { DataSource } from 'typeorm';
import { CAPTURE_EXTRACTOR, CaptureExtractor, RawExtraction } from '../src/modules/ai/ai.types';
import { computeVoterHash } from '../src/modules/suggestions/crowd.rules';
import { AccountDeletionService } from '../src/modules/users/account-deletion.service';
import { api, consentedUser, startApp, uname } from './helpers/app';

let appCounter = 0;
/** A unique app name per test: templates are shared by every user of an app. */
const uapp = () => `my.test.wallet${++appCounter}.${Date.now() % 1_000_000}`;

const note = (
  id: string,
  text = 'RM 0.10 received from TANING MARIO for [ME]',
  app = 'my.com.tngdigital.ewallet',
) => ({
  id,
  app,
  title: "Touch 'n Go eWallet",
  text,
  postedAt: '2026-12-03T04:12:00.000Z',
});

const reading = (o: Partial<RawExtraction> = {}): RawExtraction => ({
  id: 'a',
  isPayment: true,
  type: 'received',
  amountSen: 10,
  counterparty: 'TANING MARIO',
  counterpartyKind: 'person',
  categoryId: 'income',
  confidence: 0.9,
  ...o,
});

const hashOf = (userId: string) => computeVoterHash('e2e-crowd-secret', userId);

describe('POST /v1/capture/extract without an AI key (BR-AIX-01, BR-AIX-04)', () => {
  let app: INestApplication;
  let user: string;

  beforeAll(async () => {
    ({ app } = await startApp());
    user = (await consentedUser(app, 'cx')).username;
  });
  afterAll(async () => app.close());

  const extract = (body: object, as = user) => api(app, as).post('/v1/capture/extract').send(body);

  it('needs auth and consent', async () => {
    await request(app.getHttpServer())
      .post('/v1/capture/extract')
      .send({ items: [note('a')] })
      .expect(401);
    await extract({ items: [note('a')] }, uname('nc'))
      .expect(403)
      .expect((r) => expect(r.body.error.code).toBe('CONSENT_REQUIRED'));
    await request(app.getHttpServer()).get('/v1/capture/templates').expect(401);
    await api(app, uname('nc')).get('/v1/capture/templates').expect(403);
    await api(app, uname('nc'))
      .post('/v1/capture/feedback')
      .send({ items: [{ templateId: 'a'.repeat(64), isPayment: true }] })
      .expect(403);
  });

  it('validates: 1..20 items, id shape, text, dates and channel', async () => {
    const many = Array.from({ length: 21 }, (_, i) => note(`n${i}`));
    await extract({ items: many }).expect(400);
    await extract({ items: [] }).expect(400);
    await extract({ items: [note('has space')] }).expect(400);
    await extract({ items: [note('x'.repeat(65))] }).expect(400);
    await extract({ items: [note('a', '')] }).expect(400);
    await extract({ items: [note('a', 'x'.repeat(2001))] }).expect(400);
    await extract({ items: [{ ...note('a'), postedAt: 'yesterday' }] }).expect(400);
    await extract({ items: [{ ...note('a'), userId: 'u' }] }).expect(400);
    await extract({ items: [{ ...note('a'), channel: 'c'.repeat(201) }] }).expect(400);
    await extract({ items: [{ ...note('a'), channel: 7 }] }).expect(400);
  });

  it('validates templates and feedback', async () => {
    await api(app, user).get('/v1/capture/templates?since=yesterday').expect(400);
    const feedback = (body: object) => api(app, user).post('/v1/capture/feedback').send(body);
    await feedback({ items: [] }).expect(400);
    await feedback({ items: [{ templateId: 'xyz', isPayment: true }] }).expect(400);
    await feedback({ items: [{ templateId: 'A'.repeat(64), isPayment: true }] }).expect(400);
    await feedback({ items: [{ templateId: 'a'.repeat(64), isPayment: 'no' }] }).expect(400);
    const many = Array.from({ length: 51 }, () => ({
      templateId: 'a'.repeat(64),
      isPayment: true,
    }));
    await feedback({ items: many }).expect(400);
    // Unknown ids are ignored.
    await feedback({ items: [{ templateId: 'a'.repeat(64), isPayment: true }] }).expect(204);
  });

  it('answers 503 AI_UNAVAILABLE when no template answers, so the phone keeps its own reading', async () => {
    const appName = uapp();
    const res = await extract({
      items: Array.from({ length: 20 }, (_, i) => note(`n${i}`, undefined, appName)),
    }).expect(503);
    expect(res.body.error.code).toBe('AI_UNAVAILABLE');
  });
});

describe('POST /v1/capture/extract with an AI reader (BR-AIX-03, ADR 0025)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let extractor: CaptureExtractor;

  beforeAll(async () => {
    ({ app, ds } = await startApp({ ANTHROPIC_API_KEY: 'sk-test-not-used' }));
    extractor = app.get<CaptureExtractor>(CAPTURE_EXTRACTOR);
  });
  afterAll(async () => app.close());
  afterEach(() => jest.restoreAllMocks());

  const extract = (as: string, items: object[]) =>
    api(app, as).post('/v1/capture/extract').send({ items });
  const user = async () => consentedUser(app, 'cx');
  const answerWith = (...results: RawExtraction[]) =>
    jest.spyOn(extractor, 'extract').mockResolvedValue({ model: 'claude-haiku-5-5', results });

  it('one call for the batch; validated readings for sent ids only', async () => {
    const u = await user();
    const appName = uapp();
    const spy = answerWith(
      reading({ categoryId: 'food' }), // not a Received id: dropped to null
      reading({ id: 'not-sent', type: 'spent', counterparty: 'X', counterpartyKind: 'business' }),
    );
    const res = await extract(u.username, [
      note('a', undefined, appName),
      note('b', 'Get 20% cashback this weekend!', appName),
    ]).expect(200);
    expect(spy).toHaveBeenCalledTimes(1);
    expect(spy.mock.calls[0][0].map((i) => i.id)).toEqual(['a', 'b']);
    expect(spy.mock.calls[0][0][0]).toEqual({
      id: 'a',
      app: appName,
      title: "Touch 'n Go eWallet",
      text: 'RM 0.10 received from TANING MARIO for [ME]',
      postedAt: '2026-12-03T04:12:00.000Z',
    });
    expect(res.body).toEqual({
      model: 'claude-haiku-5-5',
      results: [
        {
          id: 'a',
          isPayment: true,
          type: 'received',
          amountSen: 10,
          currency: 'MYR',
          counterparty: 'TANING MARIO',
          counterpartyKind: 'person',
          categoryId: null,
          confidence: 0.9,
          source: 'ai',
          templateId: expect.stringMatching(/^[0-9a-f]{64}$/),
        },
      ],
    });
  });

  it('learns a template, answers others from it, trusts it at 3 voters, publishes and rejects it', async () => {
    const appName = uapp();
    const [u1, u2, u3, u4] = [await user(), await user(), await user(), await user()];
    const before = new Date(Date.now() - 1000).toISOString();

    // User 1: the AI reads it; a candidate is stored.
    const spy = answerWith(reading());
    const first = await extract(u1.username, [note('a', undefined, appName)]).expect(200);
    const id: string = first.body.results[0].templateId;
    expect(first.body.results[0].source).toBe('ai');
    const row = async () =>
      (await ds.query(`SELECT * FROM capture_templates WHERE id = $1`, [id]))[0];
    expect(await row()).toMatchObject({
      app: appName,
      title: "touch 'n go ewallet",
      body: '{AMT} received from {CP} for [me]',
      is_payment: true,
      type: 'received',
      counterparty_kind: 'person',
      category_id: 'income',
      amount_index: 0,
      status: 'candidate',
    });
    // Candidates never leave the server.
    const early = await api(app, u1.username).get('/v1/capture/templates').expect(200);
    expect(early.body.templates.map((t: { id: string }) => t.id)).not.toContain(id);

    // User 2: answered by the template without an AI call.
    spy.mockClear();
    const second = await extract(u2.username, [
      note('b', 'RM 1,234.50 received from LIM JIA WEI for [ME]', appName),
    ]).expect(200);
    expect(spy).not.toHaveBeenCalled();
    expect(second.body.results).toEqual([
      {
        id: 'b',
        isPayment: true,
        type: 'received',
        amountSen: 123450,
        currency: 'MYR',
        counterparty: 'LIM JIA WEI',
        counterpartyKind: 'person',
        categoryId: 'income',
        confidence: 0.9,
        source: 'template',
        templateId: id,
      },
    ]);
    expect((await row()).status).toBe('candidate');

    // User 3 makes 3 distinct voters: trusted.
    await extract(u3.username, [note('c', 'RM 5 received from ALI for [ME]', appName)]).expect(200);
    expect(spy).not.toHaveBeenCalled();
    expect((await row()).status).toBe('trusted');
    expect(
      await ds.query(`SELECT 1 FROM capture_template_seen WHERE template_id = $1`, [id]),
    ).toHaveLength(3);

    // GET templates: trusted ones, with serverTime for the next call.
    const all = await api(app, u4.username).get('/v1/capture/templates').expect(200);
    expect(Date.parse(all.body.serverTime)).not.toBeNaN();
    expect(all.body.templates).toContainEqual({
      id,
      app: appName,
      title: "touch 'n go ewallet",
      body: '{AMT} received from {CP} for [me]',
      status: 'trusted',
      isPayment: true,
      type: 'received',
      counterpartyKind: 'person',
      categoryId: 'income',
      amountIndex: 0,
      updatedAt: expect.any(String),
    });
    const later = await api(app, u4.username)
      .get(`/v1/capture/templates?since=${encodeURIComponent(all.body.serverTime)}`)
      .expect(200);
    expect(later.body.templates.map((t: { id: string }) => t.id)).not.toContain(id);

    // Feedback: 3 users say "Not a payment"; one agrees. 3 > 1: rejected.
    const vote = (as: string, isPayment: boolean) =>
      api(app, as)
        .post('/v1/capture/feedback')
        .send({ items: [{ templateId: id, isPayment }] })
        .expect(204);
    await vote(u1.username, true);
    await vote(u2.username, false);
    await vote(u3.username, true);
    await vote(u3.username, false); // the latest vote counts
    expect((await row()).status).toBe('trusted');
    await vote(u4.username, false);
    expect((await row()).status).toBe('rejected');

    const changed = await api(app, u4.username)
      .get(`/v1/capture/templates?since=${encodeURIComponent(before)}`)
      .expect(200);
    expect(changed.body.templates).toContainEqual(
      expect.objectContaining({ id, status: 'rejected' }),
    );
    const fresh = await api(app, u4.username).get('/v1/capture/templates').expect(200);
    expect(fresh.body.templates.map((t: { id: string }) => t.id)).not.toContain(id);

    // A rejected wording goes to the AI again and is not stored anew.
    spy.mockClear();
    const again = await extract(u4.username, [note('a', undefined, appName)]).expect(200);
    expect(spy).toHaveBeenCalledTimes(1);
    expect(again.body.results[0]).toMatchObject({ source: 'ai', templateId: null });
    expect((await row()).status).toBe('rejected');

    // Account deletion removes the user's seen marks and votes.
    const h1 = hashOf(u1.id);
    expect(
      await ds.query(
        `SELECT 1 FROM capture_template_seen WHERE voter_hash = $1
         UNION ALL SELECT 1 FROM capture_template_votes WHERE voter_hash = $1`,
        [h1],
      ),
    ).toHaveLength(2);
    await api(app, u1.username).delete('/v1/me').expect(202);
    await app.get(AccountDeletionService).processPending();
    expect(
      await ds.query(
        `SELECT 1 FROM capture_template_seen WHERE voter_hash = $1
         UNION ALL SELECT 1 FROM capture_template_votes WHERE voter_hash = $1`,
        [h1],
      ),
    ).toHaveLength(0);
  });

  it('no AI answer: template hits are still returned; nothing answered is a 503', async () => {
    const appName = uapp();
    const u = await user();
    answerWith(reading());
    await extract(u.username, [note('a', undefined, appName)]).expect(200);
    jest.restoreAllMocks();
    jest.spyOn(extractor, 'extract').mockResolvedValue(null);
    const res = await extract(u.username, [
      note('otp', 'Your OTP is 123456', appName),
      note('hit', 'RM 3.00 received from ALI for [ME]', appName),
    ]).expect(200);
    expect(res.body.results.map((r: { id: string; source: string }) => [r.id, r.source])).toEqual([
      ['hit', 'template'],
    ]);
    const none = await extract(u.username, [note('otp', 'Your OTP is 123456', appName)]).expect(
      503,
    );
    expect(none.body.error.code).toBe('AI_UNAVAILABLE');
  });

  it('promotion channels: 5 non-payment templates and no payment one', async () => {
    const appName = uapp();
    const u = await user();
    jest.spyOn(extractor, 'extract').mockImplementation(async (items) => ({
      model: 'claude-haiku-5-5',
      results: items.map((i) =>
        i.text.startsWith('Paid')
          ? reading({ id: i.id, type: 'spent', amountSen: 500, counterparty: null })
          : reading({
              id: i.id,
              isPayment: false,
              type: null,
              categoryId: null,
              amountSen: null,
              counterparty: null,
              counterpartyKind: 'unknown',
            }),
      ),
    }));
    const wordings = ['Win big', 'Flash sale', 'Weekend deal', 'New rewards', 'Spin and win'];
    const promo = (i: number, channel: string) => ({
      ...note(`p${i}`, `${wordings[i]} (${channel}): up to RM50 off`, appName),
      channel,
    });
    for (let i = 0; i < 4; i++) await extract(u.username, [promo(i, 'promo')]).expect(200);
    // The same wording again is answered by its template and does not count twice.
    await extract(u.username, [promo(0, 'promo')]).expect(200);
    const channels = async () =>
      (await api(app, u.username).get('/v1/capture/templates').expect(200)).body.promoChannels;
    expect(await channels()).not.toContainEqual({ app: appName, channel: 'promo' });
    await extract(u.username, [promo(4, 'promo')]).expect(200);
    expect(await channels()).toContainEqual({ app: appName, channel: 'promo' });
    // A channel that also carried a payment is never one.
    for (let i = 0; i < 5; i++) await extract(u.username, [promo(i, 'mixed')]).expect(200);
    await extract(u.username, [
      { ...note('pay', 'Paid RM5.00 with your card', appName), channel: 'mixed' },
    ]).expect(200);
    expect(await channels()).not.toContainEqual({ app: appName, channel: 'mixed' });
  });
});

describe('the daily AI quota (ADR 0025)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let extractor: CaptureExtractor;

  beforeAll(async () => {
    ({ app, ds } = await startApp({
      ANTHROPIC_API_KEY: 'sk-test-not-used',
      AI_EXTRACT_USER_DAILY: '2',
    }));
    extractor = app.get<CaptureExtractor>(CAPTURE_EXTRACTOR);
  });
  afterAll(async () => app.close());

  it('items over the quota are not sent and get no answer; template hits are free', async () => {
    const appName = uapp();
    const u = await consentedUser(app, 'cq');
    const spy = jest.spyOn(extractor, 'extract').mockImplementation(async (items) => ({
      model: 'claude-haiku-5-5',
      results: items.map((i) => reading({ id: i.id, confidence: 0.5 })),
    }));
    const extract = (items: object[]) =>
      api(app, u.username).post('/v1/capture/extract').send({ items }).expect(200);
    const res = await extract([
      note('a', 'RM 1 one', appName),
      note('b', 'RM 1 two', appName),
      note('c', 'RM 1 three', appName),
    ]);
    expect(spy.mock.calls[0][0].map((i) => i.id)).toEqual(['a', 'b']);
    expect(res.body.results.map((r: { id: string }) => r.id)).toEqual(['a', 'b']);
    const day = new Date().toISOString().slice(0, 10);
    expect(
      (
        await ds.query(`SELECT count FROM ai_usage WHERE scope = $1 AND day = $2`, [
          hashOf(u.id),
          day,
        ])
      )[0].count,
    ).toBe(2);

    // Out for today: nothing is sent.
    spy.mockClear();
    expect((await extract([note('d', 'RM 1 four', appName)])).body.results).toEqual([]);
    expect(spy).not.toHaveBeenCalled();

    // A template learned by someone else still answers.
    const other = await consentedUser(app, 'cq');
    spy.mockImplementation(async (items) => ({
      model: 'claude-haiku-5-5',
      results: items.map((i) => reading({ id: i.id, type: 'spent', counterparty: null })),
    }));
    await api(app, other.username)
      .post('/v1/capture/extract')
      .send({ items: [note('x', 'Paid RM 0.10 at the counter', appName)] })
      .expect(200);
    spy.mockClear();
    const hit = await extract([note('y', 'Paid RM 7.20 at the counter', appName)]);
    expect(spy).not.toHaveBeenCalled();
    expect(hit.body.results).toEqual([
      expect.objectContaining({ id: 'y', source: 'template', amountSen: 720 }),
    ]);
    spy.mockRestore();
  });
});
