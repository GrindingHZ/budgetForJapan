import { AppError } from '../../../common/errors/app-error';
import { AppConfig } from '../../../config/app-config';
import type { CaptureExtractor, RawExtraction } from '../../ai/ai.types';
import {
  answerFromTemplate,
  candidateFrom,
  dedupeById,
  Extraction,
  GLOBAL_USAGE_SCOPE,
  isPromoChannel,
  quotaAllowance,
  shouldReject,
  shouldTrust,
  utcDay,
  validateExtractions,
  type ActiveTemplate,
  type TemplateVerdict,
} from '../capture.rules';
import type { CaptureTemplatesRepository } from '../capture-templates.repository';
import { CaptureTemplatesService } from '../capture-templates.service';
import { CaptureService } from '../capture.service';
import type { TemplateStatus } from '../entities/capture-template.entity';
import { templateId } from '../skeleton';

const reading = (o: Record<string, unknown> = {}) => ({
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

const TNG = 'my.com.tngdigital.ewallet';
const TITLE = "Touch 'n Go eWallet";

describe('capture.rules (BR-AIX-03)', () => {
  it('keeps the first reading of each sent id and drops unsent or malformed ones', () => {
    const out = validateExtractions(
      ['a', 'b', 'c'],
      [
        reading(),
        reading({ categoryId: 'food' }), // second answer for "a"
        reading({ id: 'zzz' }),
        reading({ id: 'b', isPayment: 'yes' }),
        reading({ id: 'c', confidence: Number.NaN }),
        null,
        'x',
      ],
    );
    expect(out).toEqual([{ ...reading(), currency: 'MYR' }]);
  });

  it('makes each field valid on its own; the currency follows the amount', () => {
    const [r] = validateExtractions(
      ['a'],
      [
        reading({
          type: 'spent',
          categoryId: 'income', // a Received id on a Spent reading
          amountSen: 12.5,
          counterparty: '  ',
          counterpartyKind: 'shop',
          confidence: 1.4,
        }),
      ],
    );
    expect(r).toMatchObject({
      type: 'spent',
      categoryId: null,
      amountSen: null,
      currency: null,
      counterparty: null,
      counterpartyKind: 'unknown',
      confidence: 1,
    });
    const [noType] = validateExtractions(['a'], [reading({ type: 'both', confidence: -1 })]);
    expect(noType).toMatchObject({ type: null, categoryId: null, confidence: 0 });
    expect(validateExtractions(['a'], [reading({ amountSen: -5 })])[0].amountSen).toBeNull();
    expect(
      validateExtractions(['a'], [reading({ type: 'spent', categoryId: 'transfer_out' })])[0]
        .categoryId,
    ).toBeNull(); // retired id (ADR 0022)
  });

  it('the holder ([ME]) is never the counterparty; long names are cut to 120', () => {
    expect(validateExtractions(['a'], [reading({ counterparty: '[ME]' })])[0].counterparty).toBe(
      null,
    );
    expect(
      validateExtractions(['a'], [reading({ counterparty: 'Savings of [me]' })])[0].counterparty,
    ).toBeNull();
    expect(
      validateExtractions(['a'], [reading({ counterparty: ` ${'x'.repeat(130)} ` })])[0]
        .counterparty,
    ).toBe('x'.repeat(120));
  });

  it('dedupes ids keeping the first', () => {
    expect(
      dedupeById([
        { id: 'a', n: 1 },
        { id: 'b', n: 2 },
        { id: 'a', n: 3 },
      ]),
    ).toEqual([
      { id: 'a', n: 1 },
      { id: 'b', n: 2 },
    ]);
  });
});

describe('capture.rules: learned templates (ADR 0025)', () => {
  const note = { app: TNG, title: TITLE, text: 'RM 0.10 received from TANING MARIO for [ME]' };
  const valid = (o: Record<string, unknown> = {}): Extraction =>
    validateExtractions(['a'], [reading(o)])[0];

  it('a payment becomes a candidate with its amount index and masked skeletons', () => {
    expect(candidateFrom(note, valid())).toEqual({
      id: templateId(TNG, "touch 'n go ewallet", '{AMT} received from {CP} for [me]'),
      app: TNG,
      title: "touch 'n go ewallet",
      body: '{AMT} received from {CP} for [me]',
      isPayment: true,
      type: 'received',
      counterpartyKind: 'person',
      categoryId: 'income',
      amountIndex: 0,
      confidence: 0.9,
    });
  });

  it('stores nothing below 0.7, or for a payment without type, amount or a found amount', () => {
    expect(candidateFrom(note, valid({ confidence: 0.69 }))).toBeNull();
    expect(candidateFrom(note, valid({ confidence: 0.7 }))).not.toBeNull();
    expect(candidateFrom(note, valid({ type: null }))).toBeNull();
    expect(candidateFrom(note, valid({ amountSen: null }))).toBeNull();
    expect(candidateFrom(note, valid({ amountSen: 11 }))).toBeNull();
  });

  it('a counterparty that is not in the text: no payment template; a non-payment drops it', () => {
    expect(candidateFrom(note, valid({ counterparty: 'TANING M.' }))).toBeNull();
    const promo = {
      app: TNG,
      title: 'Deals',
      text: 'Get RM5 cashback at FAMILYMART this weekend',
    };
    const t = candidateFrom(
      promo,
      valid({ isPayment: false, type: null, counterparty: 'Family Mart', amountSen: 500 }),
    );
    expect(t).toMatchObject({
      title: 'deals',
      body: 'get {AMT} cashback at familymart this weekend',
      isPayment: false,
      type: null,
      categoryId: null,
      amountIndex: null,
    });
    // A found counterparty is masked in a non-payment too.
    expect(
      candidateFrom(
        promo,
        valid({ isPayment: false, type: null, counterparty: 'FAMILYMART', amountSen: null }),
      )?.body,
    ).toBe('get {AMT} cashback at {CP} this weekend');
  });

  it('a spending wording with a shop keeps no category; one without a shop keeps it', () => {
    const paid = { app: TNG, title: TITLE, text: 'You have paid RM4.20 to Rapid KL.' };
    const shop = candidateFrom(
      paid,
      valid({
        type: 'spent',
        categoryId: 'transport',
        amountSen: 420,
        counterparty: 'Rapid KL',
        counterpartyKind: 'business',
      }),
    );
    expect(shop).toMatchObject({ body: 'you have paid {AMT} to {CP}.', categoryId: null });
    const ride = candidateFrom(
      {
        app: 'com.grabtaxi.passenger',
        title: 'Grab',
        text: 'Your ride is complete. RM17.60 charged.',
      },
      valid({ type: 'spent', categoryId: 'transport', amountSen: 1760, counterparty: null }),
    );
    expect(ride).toMatchObject({ categoryId: 'transport' });
    // A template stored with a shop category before the rule answers without it.
    const old: ActiveTemplate = { ...shop!, categoryId: 'transport', status: 'trusted' };
    expect(
      answerFromTemplate('x', old, { counterparty: 'Tealive', amountSen: 850 }).categoryId,
    ).toBeNull();
  });

  it('a payment with no counterparty is learned without {CP}', () => {
    const t = candidateFrom(
      { app: 'Google Wallet', title: null, text: 'RM 9.90 with Visa' },
      valid({ type: 'spent', categoryId: 'food', amountSen: 990, counterparty: null }),
    );
    expect(t).toMatchObject({ title: '', body: '{AMT} with visa', amountIndex: 0 });
  });

  it('a template answer: fields from the template, name and amount from the match', () => {
    const t: ActiveTemplate = { ...candidateFrom(note, valid())!, status: 'candidate' };
    const match = { counterparty: 'LIM JIA WEI', amountSen: 2500 };
    expect(answerFromTemplate('x', t, match)).toEqual({
      id: 'x',
      isPayment: true,
      type: 'received',
      amountSen: 2500,
      currency: 'MYR',
      counterparty: 'LIM JIA WEI',
      counterpartyKind: 'person',
      categoryId: 'income',
      confidence: 0.9,
      source: 'template',
      templateId: t.id,
    });
    const low = { ...t, confidence: 0.75 };
    expect(answerFromTemplate('x', low, match).confidence).toBe(0.75);
    expect(answerFromTemplate('x', { ...low, status: 'trusted' }, match).confidence).toBe(0.9);
    expect(answerFromTemplate('x', t, { counterparty: '[ME]', amountSen: null })).toMatchObject({
      counterparty: null,
      amountSen: null,
      currency: null,
    });
  });

  it('promotion at 3 distinct voters; rejection at 3 disagreeing votes that outnumber', () => {
    expect(shouldTrust('candidate', 2)).toBe(false);
    expect(shouldTrust('candidate', 3)).toBe(true);
    expect(shouldTrust('rejected', 9)).toBe(false);
    expect(shouldReject({ agree: 0, disagree: 2 })).toBe(false);
    expect(shouldReject({ agree: 2, disagree: 3 })).toBe(true);
    expect(shouldReject({ agree: 3, disagree: 3 })).toBe(false);
  });

  it('promotion channels: 5+ non-payment templates and no payment one', () => {
    expect(isPromoChannel({ payments: 0, nonPayments: 5 })).toBe(true);
    expect(isPromoChannel({ payments: 0, nonPayments: 4 })).toBe(false);
    expect(isPromoChannel({ payments: 1, nonPayments: 50 })).toBe(false);
  });

  it('the quota grants what fits in both daily limits; the day is UTC', () => {
    const limits = { user: 50, global: 20000 };
    expect(quotaAllowance(5, { user: 0, global: 0 }, limits)).toBe(5);
    expect(quotaAllowance(5, { user: 48, global: 0 }, limits)).toBe(2);
    expect(quotaAllowance(5, { user: 0, global: 19999 }, limits)).toBe(1);
    expect(quotaAllowance(5, { user: 60, global: 0 }, limits)).toBe(0);
    expect(utcDay(new Date('2026-12-05T23:30:00+08:00'))).toBe('2026-12-05');
    expect(utcDay(new Date('2026-12-06T07:59:00+08:00'))).toBe('2026-12-05');
  });
});

/** In-memory CaptureTemplatesRepository with the same rules as the SQL. */
class FakeTemplatesRepo {
  rows = new Map<string, TemplateVerdict & { status: TemplateStatus; updatedAt: Date }>();
  seen = new Map<string, Set<string>>();
  votes = new Map<string, Map<string, boolean>>();
  channels = new Map<string, { payments: number; nonPayments: number }>();
  usage = new Map<string, number>();
  listActiveCalls = 0;

  async listActive(app: string): Promise<ActiveTemplate[]> {
    this.listActiveCalls += 1;
    return [...this.rows.values()]
      .filter((r) => r.app === app && r.status !== 'rejected')
      .sort((a, b) => Number(b.status === 'trusted') - Number(a.status === 'trusted'))
      .map(({ updatedAt: _u, ...r }) => r as ActiveTemplate);
  }
  async insertCandidate(t: TemplateVerdict) {
    const old = this.rows.get(t.id);
    if (old) return old.status;
    this.rows.set(t.id, { ...t, status: 'candidate', updatedAt: new Date() });
    return 'inserted' as const;
  }
  async markSeen(ids: string[], voter: string) {
    for (const id of ids) {
      if (this.rows.get(id)?.status === 'rejected') continue;
      this.seen.set(id, (this.seen.get(id) ?? new Set()).add(voter));
    }
    return ids
      .filter((id) => this.rows.get(id)?.status === 'candidate')
      .map((id) => ({ id, app: this.rows.get(id)!.app, seen: this.seen.get(id)?.size ?? 0 }));
  }
  private setStatus(ids: string[], status: TemplateStatus, from: (s: TemplateStatus) => boolean) {
    const apps: string[] = [];
    for (const id of ids) {
      const r = this.rows.get(id);
      if (r && from(r.status)) {
        r.status = status;
        apps.push(r.app);
      }
    }
    return apps;
  }
  async promote(ids: string[]) {
    return this.setStatus(ids, 'trusted', (s) => s === 'candidate');
  }
  async reject(ids: string[]) {
    return this.setStatus(ids, 'rejected', (s) => s !== 'rejected');
  }
  async bumpChannel(app: string, channel: string, isPayment: boolean) {
    const k = `${app}|${channel}`;
    const s = this.channels.get(k) ?? { payments: 0, nonPayments: 0 };
    if (isPayment) s.payments += 1;
    else s.nonPayments += 1;
    this.channels.set(k, s);
  }
  async listPublished() {
    return [...this.rows.values()].filter((r) => r.status === 'trusted');
  }
  async listPaymentFreeChannels() {
    return [...this.channels]
      .filter(([, s]) => s.payments === 0)
      .map(([k, s]) => ({ app: k.split('|')[0], channel: k.split('|')[1], ...s }));
  }
  async vote(items: { templateId: string; isPayment: boolean }[], voter: string) {
    const known = items.filter((i) => this.rows.has(i.templateId));
    for (const i of known) {
      this.votes.set(
        i.templateId,
        (this.votes.get(i.templateId) ?? new Map()).set(voter, i.isPayment),
      );
    }
    return known.map((i) => {
      const t = this.rows.get(i.templateId)!;
      const vs = [...(this.votes.get(i.templateId)?.values() ?? [])];
      return {
        id: t.id,
        status: t.status,
        agree: vs.filter((v) => v === t.isPayment).length,
        disagree: vs.filter((v) => v !== t.isPayment).length,
      };
    });
  }
  async reserveAiReads(
    voter: string,
    day: string,
    wanted: number,
    limits: { user: number; global: number },
  ) {
    const u = `${voter}|${day}`;
    const g = `${GLOBAL_USAGE_SCOPE}|${day}`;
    const granted = quotaAllowance(
      wanted,
      { user: this.usage.get(u) ?? 0, global: this.usage.get(g) ?? 0 },
      limits,
    );
    this.usage.set(u, (this.usage.get(u) ?? 0) + granted);
    this.usage.set(g, (this.usage.get(g) ?? 0) + granted);
    return granted;
  }
  async removeVoter() {
    return 0;
  }
}

describe('CaptureService.extract (BR-AIX-04, ADR 0025)', () => {
  const item = (id: string, text = 'RM 0.10 received from TANING MARIO for [ME]') => ({
    id,
    app: TNG,
    title: TITLE,
    text,
  });

  async function code(p: Promise<unknown>): Promise<string> {
    try {
      await p;
      return 'resolved';
    } catch (e) {
      return e instanceof AppError ? e.code : 'other';
    }
  }

  let repo: FakeTemplatesRepo;
  let extractor: jest.Mocked<CaptureExtractor>;
  let now: Date;
  function make(
    withExtractor = true,
    env: Record<string, string> = {},
  ): { svc: CaptureService; templates: CaptureTemplatesService } {
    const config = AppConfig.fromEnv({ NODE_ENV: 'test', ...env });
    const clock = { now: () => now };
    const templates = new CaptureTemplatesService(
      repo as unknown as CaptureTemplatesRepository,
      config,
      clock,
    );
    return {
      svc: new CaptureService(withExtractor ? extractor : null, templates, config, clock),
      templates,
    };
  }
  const answer = (...results: Record<string, unknown>[]) => ({
    model: 'claude-haiku-5-5',
    results: results as unknown as RawExtraction[],
  });

  beforeEach(() => {
    repo = new FakeTemplatesRepo();
    extractor = { extract: jest.fn() };
    now = new Date('2026-12-05T04:00:00.000Z');
  });

  it('no extractor (no ANTHROPIC_API_KEY) and no template is 503 AI_UNAVAILABLE', async () => {
    await expect(code(make(false).svc.extract('u1', [item('a')]))).resolves.toBe('AI_UNAVAILABLE');
  });

  it('no answer or a thrown error is 503 AI_UNAVAILABLE', async () => {
    const { svc } = make();
    extractor.extract.mockResolvedValueOnce(null);
    await expect(code(svc.extract('u1', [item('a')]))).resolves.toBe('AI_UNAVAILABLE');
    extractor.extract.mockRejectedValueOnce(new Error('boom'));
    await expect(code(svc.extract('u1', [item('a')]))).resolves.toBe('AI_UNAVAILABLE');
  });

  it('sends each id once and returns the validated readings with source ai', async () => {
    const { svc } = make();
    extractor.extract.mockResolvedValue(
      answer(
        reading(),
        reading({ id: 'never-sent' }),
        reading({ id: 'b', isPayment: false, type: null, categoryId: null, amountSen: null }),
      ),
    );
    const out = await svc.extract('u1', [
      { ...item('a'), title: null },
      {
        ...item('b', 'Get 20% cashback this weekend!'),
        postedAt: '2026-12-03T00:00:00Z',
      },
      item('a', 'a different text with the same id'),
    ]);
    expect(extractor.extract).toHaveBeenCalledWith([
      {
        id: 'a',
        app: TNG,
        title: null,
        text: 'RM 0.10 received from TANING MARIO for [ME]',
        postedAt: null,
      },
      {
        id: 'b',
        app: TNG,
        title: TITLE,
        text: 'Get 20% cashback this weekend!',
        postedAt: '2026-12-03T00:00:00Z',
      },
    ]);
    expect(out.model).toBe('claude-haiku-5-5');
    expect(out.results.map((r) => [r.id, r.source])).toEqual([
      ['a', 'ai'],
      ['b', 'ai'],
    ]);
    expect(out.results[0]).toMatchObject({ currency: 'MYR', templateId: expect.any(String) });
    expect(out.results[1]).toMatchObject({ isPayment: false, type: null, currency: null });
  });

  it('learns from user 1, answers user 2 without the AI, trusts at user 3', async () => {
    const { svc } = make();
    extractor.extract.mockResolvedValue(answer(reading()));
    const first = await svc.extract('u1', [item('a')]);
    const id = first.results[0].templateId!;
    expect(first.results[0]).toMatchObject({ source: 'ai', templateId: id });
    expect(repo.rows.get(id)?.status).toBe('candidate');
    expect(repo.seen.get(id)).toEqual(new Set([make().templates.voterHash('u1')]));

    extractor.extract.mockClear();
    const second = await svc.extract('u2', [
      item('x', 'RM 1,234.50 received from LIM JIA WEI for [ME]'),
    ]);
    expect(extractor.extract).not.toHaveBeenCalled();
    expect(second.results).toEqual([
      {
        id: 'x',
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
    expect(repo.rows.get(id)?.status).toBe('candidate');
    // The same voter again does not count twice.
    await svc.extract('u2', [item('y')]);
    expect(repo.rows.get(id)?.status).toBe('candidate');
    await svc.extract('u3', [item('z')]);
    expect(repo.rows.get(id)?.status).toBe('trusted');
    expect(extractor.extract).not.toHaveBeenCalled();
    // Template hits do not count toward the quota.
    expect(repo.usage.get(`${make().templates.voterHash('u2')}|2026-12-05`)).toBeUndefined();
  });

  it('the per-app cache serves repeated requests and is dropped on writes', async () => {
    const { svc } = make();
    extractor.extract.mockResolvedValue(answer(reading()));
    await svc.extract('u1', [item('a')]); // load, insert (invalidate)
    const calls = repo.listActiveCalls;
    await svc.extract('u2', [item('b')]); // reload after the insert
    await svc.extract('u4', [item('c')]); // cached
    expect(repo.listActiveCalls).toBe(calls + 1);
    now = new Date(now.getTime() + 61_000);
    await svc.extract('u4', [item('d')]);
    expect(repo.listActiveCalls).toBe(calls + 2);
  });

  it('a template answers even without an AI reader; misses are left out', async () => {
    extractor.extract.mockResolvedValue(answer(reading()));
    await make().svc.extract('u1', [item('a')]);
    const out = await make(false).svc.extract('u2', [
      item('hit'),
      item('miss', 'Your OTP is 123456'),
    ]);
    expect(out.results.map((r) => [r.id, r.source])).toEqual([['hit', 'template']]);
    expect(out.model).toBe('claude-haiku-5-5');
    extractor.extract.mockResolvedValue(null);
    const again = await make().svc.extract('u3', [item('miss', 'Your OTP is 123456'), item('hit')]);
    expect(again.results.map((r) => r.id)).toEqual(['hit']);
  });

  it('quota: only what fits is sent; the rest gets no answer', async () => {
    const { svc } = make(true, { AI_EXTRACT_USER_DAILY: '2', AI_EXTRACT_GLOBAL_DAILY: '3' });
    extractor.extract.mockImplementation(async (items) =>
      answer(...items.map((i) => reading({ id: i.id, confidence: 0.5 }))),
    );
    const out = await svc.extract('u1', [item('a'), item('b'), item('c')]);
    expect(extractor.extract.mock.calls[0][0].map((i) => i.id)).toEqual(['a', 'b']);
    expect(out.results.map((r) => r.id)).toEqual(['a', 'b']);
    // The user is out for today; the global limit has 1 left for someone else.
    expect((await svc.extract('u1', [item('d')])).results).toEqual([]);
    expect(extractor.extract).toHaveBeenCalledTimes(1);
    expect((await svc.extract('u2', [item('e'), item('f')])).results.map((r) => r.id)).toEqual([
      'e',
    ]);
    // A new UTC day starts over.
    now = new Date('2026-12-06T00:00:00.000Z');
    expect((await svc.extract('u1', [item('g')])).results).toHaveLength(1);
  });

  it('low confidence stores nothing; templateId is null', async () => {
    extractor.extract.mockResolvedValue(answer(reading({ confidence: 0.6 })));
    const out = await make().svc.extract('u1', [item('a')]);
    expect(out.results[0]).toMatchObject({ source: 'ai', templateId: null, confidence: 0.6 });
    expect(repo.rows.size).toBe(0);
  });

  it('channel stats count only new templates', async () => {
    const { svc, templates } = make();
    const promo = (n: number) => ({
      ...item(`p${n}`, `Promo ${'x'.repeat(n)}: win RM${n} today`),
      channel: 'promotions',
    });
    extractor.extract.mockImplementation(async (items) =>
      answer(
        ...items.map((i) =>
          reading({ id: i.id, isPayment: false, type: null, categoryId: null, counterparty: null }),
        ),
      ),
    );
    for (let n = 1; n <= 4; n++) await svc.extract('u1', [promo(n)]);
    expect((await templates.published(null)).promoChannels).toEqual([]);
    await svc.extract('u2', [promo(1)]); // answered by the template: no new row
    expect(repo.channels.get(`${TNG}|promotions`)).toEqual({ payments: 0, nonPayments: 4 });
    await svc.extract('u1', [promo(5)]);
    expect((await templates.published(null)).promoChannels).toEqual([
      { app: TNG, channel: 'promotions' },
    ]);
  });

  it('feedback: 3 disagreeing voters reject; the wording goes back to the AI unstored', async () => {
    const { svc, templates } = make();
    extractor.extract.mockResolvedValue(answer(reading()));
    const id = (await svc.extract('u1', [item('a')])).results[0].templateId!;
    const vote = (u: string, isPayment: boolean) =>
      templates.feedback([{ templateId: id, isPayment }], templates.voterHash(u));
    await vote('u1', true);
    await vote('u2', false);
    await vote('u3', false);
    expect(repo.rows.get(id)?.status).toBe('candidate');
    // The latest vote of a voter counts; an unknown id is ignored.
    await templates.feedback(
      [
        { templateId: id, isPayment: true },
        { templateId: 'f'.repeat(64), isPayment: false },
        { templateId: id, isPayment: false },
      ],
      templates.voterHash('u4'),
    );
    expect(repo.rows.get(id)?.status).toBe('rejected');
    extractor.extract.mockClear();
    const again = await svc.extract('u5', [item('a')]);
    expect(extractor.extract).toHaveBeenCalledTimes(1);
    expect(again.results[0]).toMatchObject({ source: 'ai', templateId: null });
    expect(repo.seen.get(id)?.has(templates.voterHash('u5'))).toBe(false);
  });
});
