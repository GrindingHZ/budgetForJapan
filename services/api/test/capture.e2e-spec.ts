import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { CAPTURE_EXTRACTOR, CaptureExtractor } from '../src/modules/ai/ai.types';
import { api, consentedUser, startApp, uname } from './helpers/app';

const note = (id: string, text = 'RM 0.10 received from TANING MARIO for [ME]') => ({
  id,
  app: 'my.com.tngdigital.ewallet',
  title: "Touch 'n Go eWallet",
  text,
  postedAt: '2026-12-03T04:12:00.000Z',
});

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
  });

  it('validates: 1..20 items, id shape, text and dates', async () => {
    const many = Array.from({ length: 21 }, (_, i) => note(`n${i}`));
    await extract({ items: many }).expect(400);
    await extract({ items: [] }).expect(400);
    await extract({ items: [note('has space')] }).expect(400);
    await extract({ items: [note('x'.repeat(65))] }).expect(400);
    await extract({ items: [note('a', '')] }).expect(400);
    await extract({ items: [note('a', 'x'.repeat(2001))] }).expect(400);
    await extract({ items: [{ ...note('a'), postedAt: 'yesterday' }] }).expect(400);
    await extract({ items: [{ ...note('a'), userId: 'u' }] }).expect(400);
  });

  it('answers 503 AI_UNAVAILABLE so the phone keeps its own reading', async () => {
    const res = await extract({ items: many20() }).expect(503);
    expect(res.body.error.code).toBe('AI_UNAVAILABLE');
  });
});

describe('POST /v1/capture/extract with an AI reader (BR-AIX-03)', () => {
  let app: INestApplication;
  let user: string;
  let extractor: CaptureExtractor;

  beforeAll(async () => {
    ({ app } = await startApp({ ANTHROPIC_API_KEY: 'sk-test-not-used' }));
    extractor = app.get<CaptureExtractor>(CAPTURE_EXTRACTOR);
    user = (await consentedUser(app, 'cx')).username;
  });
  afterAll(async () => app.close());
  afterEach(() => jest.restoreAllMocks());

  it('one call for the batch; validated readings for sent ids only', async () => {
    const spy = jest.spyOn(extractor, 'extract').mockResolvedValue({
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
          categoryId: 'food', // not a Received id: dropped to null
          confidence: 0.9,
        },
        {
          id: 'not-sent',
          isPayment: true,
          type: 'spent',
          amountSen: 1,
          currency: 'MYR',
          counterparty: 'X',
          counterpartyKind: 'business',
          categoryId: 'food',
          confidence: 1,
        },
      ],
    });
    const res = await api(app, user)
      .post('/v1/capture/extract')
      .send({ items: [note('a'), note('b', 'Get 20% cashback this weekend!')] })
      .expect(200);
    expect(spy).toHaveBeenCalledTimes(1);
    expect(spy.mock.calls[0][0].map((i) => i.id)).toEqual(['a', 'b']);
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
        },
      ],
    });
  });

  it('no answer from the AI is 503 AI_UNAVAILABLE', async () => {
    jest.spyOn(extractor, 'extract').mockResolvedValue(null);
    const res = await api(app, user)
      .post('/v1/capture/extract')
      .send({ items: [note('a')] })
      .expect(503);
    expect(res.body.error.code).toBe('AI_UNAVAILABLE');
  });
});

function many20() {
  return Array.from({ length: 20 }, (_, i) => note(`n${i}`));
}
