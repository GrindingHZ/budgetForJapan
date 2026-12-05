import Anthropic from '@anthropic-ai/sdk';
import { Test } from '@nestjs/testing';
import { AppConfig } from '../../../config/app-config';
import { AppConfigModule } from '../../../config/config.module';
import { AiModule } from '../ai.module';
import { CAPTURE_EXTRACTOR, ExtractInput, INSIGHT_WRITER, InsightWriterInput } from '../ai.types';
import { classifyAiError } from '../anthropic-call';
import {
  AnthropicCaptureExtractor,
  buildExtractParams,
  EXTRACT_TIMEOUT_MS,
  extractSchema,
} from '../anthropic-capture-extractor';
import {
  AnthropicInsightWriter,
  buildInsightDirectParams,
  MAX_POLL_ERRORS,
  readBatchResult,
} from '../anthropic-insight-writer';
import { FakeInsightWriter } from '../fake-insight-writer';

function message(o: Record<string, unknown> = {}) {
  return {
    id: 'msg_1',
    type: 'message',
    role: 'assistant',
    model: 'claude-test',
    stop_reason: 'end_turn',
    stop_details: null,
    usage: { input_tokens: 11, output_tokens: 7 },
    content: [{ type: 'text', text: '{}' }],
    ...o,
  };
}

function mockClient() {
  return {
    messages: {
      parse: jest.fn(),
      batches: { create: jest.fn(), retrieve: jest.fn(), results: jest.fn() },
    },
    beta: { messages: { parse: jest.fn() } },
  };
}
const asClient = (c: ReturnType<typeof mockClient>) => c as unknown as Anthropic;

const headers = new Headers();

describe('classifyAiError (TR-AI-04: most specific first)', () => {
  it('maps SDK errors to outcomes', () => {
    expect(classifyAiError(new Anthropic.RateLimitError(429, {}, 'slow', headers))).toBe(
      'rate_limited',
    );
    expect(classifyAiError(new Anthropic.APIConnectionTimeoutError())).toBe('timeout');
    expect(classifyAiError(new Anthropic.APIUserAbortError())).toBe('timeout');
    expect(classifyAiError(new Anthropic.APIConnectionError({ message: 'x' }))).toBe(
      'connection_error',
    );
    expect(classifyAiError(new Anthropic.InternalServerError(500, {}, 'x', headers))).toBe(
      'api_error',
    );
    expect(classifyAiError(new Error('boom'))).toBe('error');
  });
});

const NOTES: ExtractInput[] = [
  {
    id: 'p1',
    app: 'my.com.tngdigital.ewallet',
    title: "Touch 'n Go eWallet",
    text: 'RM 0.10 received from TANING MARIO for [ME]',
    postedAt: '2026-12-03T04:12:00.000Z',
  },
  { id: 'p2', app: 'Google Wallet', title: null, text: 'RM 9.90 with Visa', postedAt: null },
  {
    id: 'p3',
    app: 'com.maybank2u.life',
    title: 'MAE',
    text: 'You have received RM45.00 from LIM JIA WEI.',
    postedAt: null,
  },
];

const reading = (o: Record<string, unknown> = {}) => ({
  id: 'p1',
  isPayment: true,
  type: 'received',
  amountSen: 10,
  counterparty: 'TANING MARIO',
  counterpartyKind: 'person',
  categoryId: 'income',
  confidence: 0.9,
  ...o,
});

describe('AnthropicCaptureExtractor (TR-AI-02..05, TR-AI-14)', () => {
  it('BR-AIX-02: the request holds only the masked notifications (snapshot)', () => {
    const body = JSON.parse(JSON.stringify(buildExtractParams('claude-haiku-5-5', NOTES)));
    expect(JSON.parse(body.messages[0].content)).toEqual({ notifications: NOTES });
    expect(body.messages).toHaveLength(1);
    expect(body).not.toHaveProperty('temperature');
    expect(body).not.toHaveProperty('top_p');
    expect(body).not.toHaveProperty('top_k');
    expect(body).not.toHaveProperty('thinking');
    expect(body).toMatchSnapshot();
  });

  it('BR-AIX-03: a personal name is a person; money from a person with no reason has no category', () => {
    const system = buildExtractParams('m', NOTES).system;
    expect(system).toContain('a personal name is a person unless it reads as a\n  company');
    expect(system).toContain(
      'Money received from a person with no\n  reason in the text is null; the holder picks',
    );
    // The received lines no longer send every transfer from a friend to income.
    expect(system).not.toContain('money from family or friends');
  });

  it('ADR 0025: the counterparty is copied as written; no currency is asked for', () => {
    const body = JSON.parse(JSON.stringify(buildExtractParams('m', [])));
    expect(body.system).toContain('copied exactly as written in the\n  notification');
    expect(body.system).not.toContain('currency');
    expect(JSON.stringify(body.output_config.format.schema)).not.toContain('currency');
  });

  it('BR-AIX-03: enums for type, kind and a categoryId per type', () => {
    const schema = JSON.parse(JSON.stringify(buildExtractParams('m', []))).output_config.format
      .schema;
    const variants = schema.properties.results.items.anyOf;
    const byType = (t: unknown) =>
      variants.find((v: { properties: { type: unknown } }) =>
        JSON.stringify(v.properties.type).includes(JSON.stringify(t)),
      );
    expect(byType('spent').properties.categoryId.anyOf[0].enum).toEqual([
      'food',
      'groceries',
      'transport',
      'bills',
      'shopping',
      'savings',
      'other',
    ]);
    expect(byType('received').properties.categoryId.anyOf[0].enum).toEqual(['income', 'refund']);
    expect(byType('null').properties.categoryId).toEqual({ type: 'null' });
    const parse = (r: unknown) => extractSchema().safeParse({ results: [r] }).success;
    expect(parse(reading())).toBe(true);
    expect(parse(reading({ categoryId: 'food' }))).toBe(false);
    expect(parse(reading({ type: null, categoryId: 'income' }))).toBe(false);
    expect(parse(reading({ counterpartyKind: 'shop' }))).toBe(false);
  });

  it('returns the parsed results with a 25 s deadline', async () => {
    const c = mockClient();
    const results = [reading()];
    c.messages.parse.mockResolvedValue(message({ parsed_output: { results } }));
    const x = new AnthropicCaptureExtractor(asClient(c), 'claude-haiku-5-5');
    await expect(x.extract(NOTES)).resolves.toEqual({ model: 'claude-test', results });
    const [params, options] = c.messages.parse.mock.calls[0];
    expect(params).toMatchObject({ model: 'claude-haiku-5-5', max_tokens: 4096 });
    expect(params.output_config.effort).toBe('low');
    expect(options.timeout).toBe(EXTRACT_TIMEOUT_MS);
    expect(options.signal).toBeInstanceOf(AbortSignal);
    await expect(x.extract([])).resolves.toEqual({ model: 'claude-haiku-5-5', results: [] });
    expect(c.messages.parse).toHaveBeenCalledTimes(1);
  });

  it('TR-AI-03/04: refusal, unparsed output and errors are "no answer"', async () => {
    const c = mockClient();
    const x = new AnthropicCaptureExtractor(asClient(c), 'm');
    c.messages.parse.mockResolvedValueOnce(
      message({ stop_reason: 'refusal', parsed_output: { results: [] } }),
    );
    await expect(x.extract(NOTES)).resolves.toBeNull();
    c.messages.parse.mockResolvedValueOnce(message({ parsed_output: null }));
    await expect(x.extract(NOTES)).resolves.toBeNull();
    c.messages.parse.mockRejectedValueOnce(new Anthropic.RateLimitError(429, {}, 'x', headers));
    await expect(x.extract(NOTES)).resolves.toBeNull();
    c.messages.parse.mockRejectedValueOnce(new Anthropic.APIConnectionTimeoutError());
    await expect(x.extract(NOTES)).resolves.toBeNull();
  });
});

const INPUT: InsightWriterInput = {
  month: 'November 2026',
  facts: [
    { id: 'F01', priority: 1, text: 'Needs: RM 1.00', display: ['RM 1.00'] },
    { id: 'F04', priority: 5, text: 'Top shops by spending: Mydin RM 2.00', display: ['RM 2.00'] },
  ],
};
const answer = (summary: string) =>
  message({ content: [{ type: 'text', text: JSON.stringify({ summary, factIdsUsed: ['F01'] }) }] });

describe('AnthropicInsightWriter (TR-AI-09..11)', () => {
  it('direct retry: Opus params, problems message and server-side refusal fallback', async () => {
    const c = mockClient();
    c.beta.messages.parse.mockResolvedValue(
      message({ parsed_output: { summary: 'S.', factIdsUsed: ['F01', 'F04'] } }),
    );
    const w = new AnthropicInsightWriter(asClient(c), 'claude-opus-5-5', 0);
    await expect(w.write(INPUT, ['no exclamation marks'])).resolves.toEqual({
      summary: 'S.',
      factIdsUsed: ['F01', 'F04'],
      model: 'claude-test',
    });
    const params = c.beta.messages.parse.mock.calls[0][0];
    expect(params).toMatchObject({
      model: 'claude-opus-5-5',
      max_tokens: 16000,
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
      output_config: { effort: 'medium' },
    });
    expect(params.messages).toHaveLength(2);
    expect(params.messages[1].content).toBe(
      'Your summary broke these rules: no exclamation marks. Write it again and follow every rule.',
    );
    expect(buildInsightDirectParams('m', INPUT).messages).toHaveLength(1);
  });

  it('direct: refusal, unparsed and errors give null', async () => {
    const c = mockClient();
    const w = new AnthropicInsightWriter(asClient(c), 'm', 0);
    c.beta.messages.parse.mockResolvedValueOnce(message({ stop_reason: 'refusal' }));
    await expect(w.write(INPUT)).resolves.toBeNull();
    c.beta.messages.parse.mockResolvedValueOnce(message({ parsed_output: null }));
    await expect(w.write(INPUT)).resolves.toBeNull();
    c.beta.messages.parse.mockRejectedValueOnce(new Anthropic.APIConnectionError({ message: 'x' }));
    await expect(w.write(INPUT)).resolves.toBeNull();
  });

  it('TC-INS-04: batch results returned out of order are matched by custom_id', async () => {
    const c = mockClient();
    c.messages.batches.create.mockResolvedValue({ id: 'b1', processing_status: 'in_progress' });
    c.messages.batches.retrieve
      .mockResolvedValueOnce({ id: 'b1', processing_status: 'in_progress' })
      .mockRejectedValueOnce(new Anthropic.APIConnectionError({ message: 'blip' }))
      .mockResolvedValueOnce({ id: 'b1', processing_status: 'ended' });
    c.messages.batches.results.mockResolvedValue(
      (async function* () {
        yield { custom_id: 'insight_u3_202611', result: { type: 'expired' } };
        yield {
          custom_id: 'insight_u2_202611',
          result: { type: 'succeeded', message: answer('Second user.') },
        };
        yield {
          custom_id: 'insight_other_202611',
          result: { type: 'succeeded', message: answer('x') },
        };
        yield {
          custom_id: 'insight_u1_202611',
          result: { type: 'succeeded', message: answer('First user.') },
        };
      })(),
    );
    const sleep = jest.fn().mockResolvedValue(undefined);
    const w = new AnthropicInsightWriter(asClient(c), 'claude-opus-5-5', 300_000, sleep);
    const out = await w.writeBatch(
      ['u1', 'u2', 'u3'].map((u) => ({ customId: `insight_${u}_202611`, input: INPUT })),
    );
    expect(out.get('insight_u1_202611')?.summary).toBe('First user.');
    expect(out.get('insight_u2_202611')?.summary).toBe('Second user.');
    expect(out.get('insight_u3_202611')).toBeNull();
    expect(out.has('insight_other_202611')).toBe(false);
    // Polls every 5 minutes until ended (TR-AI-10).
    expect(sleep).toHaveBeenCalledTimes(3);
    expect(sleep).toHaveBeenCalledWith(300_000);
    const created = c.messages.batches.create.mock.calls[0][0];
    expect(created.requests.map((r: { custom_id: string }) => r.custom_id)).toEqual([
      'insight_u1_202611',
      'insight_u2_202611',
      'insight_u3_202611',
    ]);
    const params = created.requests[0].params;
    expect(params).not.toHaveProperty('fallbacks'); // batches do not accept it (TR-AI-11)
    expect(params.output_config.format.type).toBe('json_schema');
  });

  it('batch: empty input, create failure and repeated poll failures give no answers', async () => {
    const c = mockClient();
    const w = new AnthropicInsightWriter(asClient(c), 'm', 0, async () => undefined);
    expect((await w.writeBatch([])).size).toBe(0);
    c.messages.batches.create.mockRejectedValueOnce(
      new Anthropic.RateLimitError(429, {}, 'x', headers),
    );
    expect((await w.writeBatch([{ customId: 'a', input: INPUT }])).size).toBe(0);
    c.messages.batches.create.mockResolvedValueOnce({ id: 'b', processing_status: 'in_progress' });
    c.messages.batches.retrieve.mockRejectedValue(
      new Anthropic.APIConnectionError({ message: 'x' }),
    );
    expect((await w.writeBatch([{ customId: 'a', input: INPUT }])).size).toBe(0);
    expect(c.messages.batches.retrieve).toHaveBeenCalledTimes(MAX_POLL_ERRORS);
  });

  it('readBatchResult: errored, refusal, no text and bad JSON are null', () => {
    expect(readBatchResult({ type: 'errored', error: {} } as never)).toBeNull();
    expect(readBatchResult({ type: 'canceled' } as never)).toBeNull();
    const ok = (m: unknown) => readBatchResult({ type: 'succeeded', message: m } as never);
    expect(ok(message({ stop_reason: 'refusal' }))).toBeNull();
    expect(ok(message({ content: [] }))).toBeNull();
    expect(ok(message({ content: [{ type: 'text', text: 'not json' }] }))).toBeNull();
    expect(ok(message({ content: [{ type: 'text', text: '{"summary":1}' }] }))).toBeNull();
    expect(ok(answer('Fine.'))).toEqual({
      summary: 'Fine.',
      factIdsUsed: ['F01'],
      model: 'claude-test',
    });
  });
});

describe('Fake providers', () => {
  it('FakeInsightWriter: links the top two facts by their display strings', async () => {
    const w = new FakeInsightWriter();
    const draft = await w.write(INPUT);
    expect(draft).toEqual({
      summary:
        'In November 2026 one of the main figures was RM 1.00, and it sits next to RM 2.00 in ' +
        'another part of the month. Both figures come from the facts listed below.',
      factIdsUsed: ['F01', 'F04'],
      model: 'fake',
    });
    expect(await w.write({ ...INPUT, facts: INPUT.facts.slice(0, 1) })).toBeNull();
    const batch = await w.writeBatch([{ customId: 'a', input: INPUT }]);
    expect(batch.get('a')?.factIdsUsed).toEqual(['F01', 'F04']);
  });
});

describe('AiModule provider choice (TR-AI-01)', () => {
  async function resolve(env: Record<string, string>) {
    const config = AppConfig.fromEnv({
      ...env,
    });
    const mod = await Test.createTestingModule({
      imports: [AppConfigModule.forRoot(config), AiModule],
    }).compile();
    return { extractor: mod.get(CAPTURE_EXTRACTOR), writer: mod.get(INSIGHT_WRITER) };
  }

  it('no extractor and a fake writer without ANTHROPIC_API_KEY, Anthropic when it is set', async () => {
    const fakes: Record<string, string>[] = [
      {},
      { ANTHROPIC_API_KEY: '  ' },
      { AI_PROVIDER: 'anthropic' },
    ];
    for (const env of fakes) {
      const fake = await resolve(env);
      expect(fake.extractor).toBeNull();
      expect(fake.writer).toBeInstanceOf(FakeInsightWriter);
    }
    const real = await resolve({ ANTHROPIC_API_KEY: 'sk-test' });
    expect(real.extractor).toBeInstanceOf(AnthropicCaptureExtractor);
    expect(real.writer).toBeInstanceOf(AnthropicInsightWriter);
  });
});
