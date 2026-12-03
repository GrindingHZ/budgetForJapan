import { AppError } from '../../../common/errors/app-error';
import type { CaptureExtractor } from '../../ai/ai.types';
import { dedupeById, validateExtractions } from '../capture.rules';
import { CaptureService } from '../capture.service';

const reading = (o: Record<string, unknown> = {}) => ({
  id: 'a',
  isPayment: true,
  type: 'received',
  amountSen: 10,
  currency: 'MYR',
  counterparty: 'TANING MARIO',
  counterpartyKind: 'person',
  categoryId: 'income',
  confidence: 0.9,
  ...o,
});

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
    expect(out).toEqual([reading()]);
  });

  it('makes each field valid on its own', () => {
    const [r] = validateExtractions(
      ['a'],
      [
        reading({
          type: 'spent',
          categoryId: 'income', // a Received id on a Spent reading
          amountSen: 12.5,
          currency: 'RM',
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

describe('CaptureService.extract (BR-AIX-04)', () => {
  const item = (id: string, text = 'RM 0.10 received from TANING MARIO for [ME]') => ({
    id,
    app: 'my.com.tngdigital.ewallet',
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

  it('no extractor (no ANTHROPIC_API_KEY) is 503 AI_UNAVAILABLE', async () => {
    await expect(code(new CaptureService(null).extract([item('a')]))).resolves.toBe(
      'AI_UNAVAILABLE',
    );
  });

  it('no answer or a thrown error is 503 AI_UNAVAILABLE', async () => {
    const extractor = { extract: jest.fn() } as jest.Mocked<CaptureExtractor>;
    const svc = new CaptureService(extractor);
    extractor.extract.mockResolvedValueOnce(null);
    await expect(code(svc.extract([item('a')]))).resolves.toBe('AI_UNAVAILABLE');
    extractor.extract.mockRejectedValueOnce(new Error('boom'));
    await expect(code(svc.extract([item('a')]))).resolves.toBe('AI_UNAVAILABLE');
  });

  it('sends each id once and returns the validated readings', async () => {
    const extractor = { extract: jest.fn() } as jest.Mocked<CaptureExtractor>;
    extractor.extract.mockResolvedValue({
      model: 'claude-haiku-5-5',
      results: [
        reading() as never,
        reading({ id: 'never-sent' }) as never,
        reading({ id: 'b', isPayment: false, type: null, categoryId: null }) as never,
      ],
    });
    const out = await new CaptureService(extractor).extract([
      item('a'),
      {
        ...item('b', 'Get 20% cashback this weekend!'),
        title: 'TNG',
        postedAt: '2026-12-03T00:00:00Z',
      },
      item('a', 'a different text with the same id'),
    ]);
    expect(extractor.extract).toHaveBeenCalledWith([
      {
        id: 'a',
        app: 'my.com.tngdigital.ewallet',
        title: null,
        text: 'RM 0.10 received from TANING MARIO for [ME]',
        postedAt: null,
      },
      {
        id: 'b',
        app: 'my.com.tngdigital.ewallet',
        title: 'TNG',
        text: 'Get 20% cashback this weekend!',
        postedAt: '2026-12-03T00:00:00Z',
      },
    ]);
    expect(out.model).toBe('claude-haiku-5-5');
    expect(out.results.map((r) => r.id)).toEqual(['a', 'b']);
    expect(out.results[1]).toMatchObject({ isPayment: false, type: null });
  });
});
