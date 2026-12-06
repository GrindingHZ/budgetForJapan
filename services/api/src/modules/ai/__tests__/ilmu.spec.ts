import Anthropic from '@anthropic-ai/sdk';
import { Test } from '@nestjs/testing';
import { AppConfig } from '../../../config/app-config';
import { AppConfigModule } from '../../../config/config.module';
import {
  FALLBACK_CHUNK,
  FallbackCaptureExtractor,
  FallbackInsightWriter,
  MAIN_EXTRACT_TIMEOUT_MS,
} from '../ai-fallback';
import { AiModule } from '../ai.module';
import {
  CAPTURE_EXTRACTOR,
  ExtractAnswer,
  ExtractInput,
  ExtractOptions,
  INSIGHT_WRITER,
  InsightDraft,
  InsightWriterInput,
} from '../ai.types';
import { EXTRACT_TIMEOUT_MS } from '../anthropic-capture-extractor';
import { ILMU_BASE_URL, ilmuClient, jsonFromReply, replyText } from '../ilmu-call';
import {
  buildIlmuExtractParams,
  IlmuCaptureExtractor,
  readIlmuExtractReply,
} from '../ilmu-capture-extractor';
import {
  buildIlmuInsightParams,
  ILMU_INSIGHT_CONCURRENCY,
  IlmuInsightWriter,
} from '../ilmu-insight-writer';

const headers = new Headers();

function message(text: string, o: Record<string, unknown> = {}) {
  return {
    id: 'msg_1',
    type: 'message',
    role: 'assistant',
    model: 'ilmu-test',
    stop_reason: 'end_turn',
    usage: { input_tokens: 11, output_tokens: 7 },
    content: [
      { type: 'thinking', thinking: '{"not": "the answer"}', signature: '' },
      { type: 'text', text },
    ],
    ...o,
  };
}

function mockClient() {
  return { messages: { create: jest.fn() } };
}
const asClient = (c: ReturnType<typeof mockClient>) => c as unknown as Anthropic;

const note = (id: string): ExtractInput => ({
  id,
  app: 'my.com.tngdigital.ewallet',
  title: "Touch 'n Go eWallet",
  text: 'RM 0.10 received from TANING MARIO for [ME]',
  postedAt: null,
});
const NOTES = [note('p1'), note('p2')];

const reading = (id: string, o: Record<string, unknown> = {}) => ({
  id,
  isPayment: true,
  type: 'received',
  amountSen: 10,
  counterparty: 'TANING MARIO',
  counterpartyKind: 'person',
  categoryId: 'income',
  confidence: 0.9,
  ...o,
});
const reply = (...ids: string[]) => JSON.stringify({ results: ids.map((id) => reading(id)) });

const INPUT: InsightWriterInput = {
  month: 'November 2026',
  facts: [
    { id: 'F01', priority: 1, text: 'Needs: RM 1,697.00', display: ['RM 1,697.00'] },
    { id: 'F04', priority: 5, text: 'Top shop: RM 320.00', display: ['RM 320.00'] },
  ],
};
const draft = (model: string): InsightDraft => ({ summary: 's', factIdsUsed: ['F01'], model });

describe('ILMU client', () => {
  it("calls ILMU's endpoint and asks it not to keep the text", async () => {
    const fetchMock = jest.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(JSON.stringify(message('{}')), {
        headers: { 'content-type': 'application/json' },
      }),
    );
    try {
      await ilmuClient('sk-ilmu', 0).messages.create({
        model: 'm',
        max_tokens: 1,
        messages: [{ role: 'user', content: 'x' }],
      });
      const [url, init] = fetchMock.mock.calls[0];
      expect(url).toBe(`${ILMU_BASE_URL}/v1/messages`);
      const sent = new Headers(init?.headers);
      expect(sent.get('x-ilmu-no-capture')).toBe('true');
      expect(sent.get('authorization')).toBe('Bearer sk-ilmu');
    } finally {
      fetchMock.mockRestore();
    }
  });

  it('finds the JSON object in a reply and skips thinking blocks', () => {
    expect(jsonFromReply('{"a": 1}')).toEqual({ a: 1 });
    expect(jsonFromReply('```json\n{"a": {"b": 2}}\n```')).toEqual({ a: { b: 2 } });
    expect(jsonFromReply('Here it is: {"a": 1} Done.')).toEqual({ a: 1 });
    expect(jsonFromReply('no json here')).toBeUndefined();
    expect(jsonFromReply('{"a": ')).toBeUndefined();
    expect(jsonFromReply('{"a": 1,}')).toBeUndefined();
    expect(replyText(message('{"a": 1}') as unknown as Anthropic.Messages.Message)).toBe(
      '{"a": 1}',
    );
  });
});

describe('IlmuCaptureExtractor', () => {
  it('BR-AIX-02: sends only the masked notifications, with the answer shape in the prompt', () => {
    const body = JSON.parse(JSON.stringify(buildIlmuExtractParams('ilmu-x', NOTES)));
    expect(JSON.parse(body.messages[0].content)).toEqual({ notifications: NOTES });
    expect(body.messages).toHaveLength(1);
    expect(body.system).toContain('"results"');
    expect(body.system).toContain('"food"');
    expect(body.system).toContain('"income"');
    expect(Object.keys(body).sort()).toEqual(['max_tokens', 'messages', 'model', 'system']);
  });

  it('accepts a reply only when it has the asked shape and one reading per notification', () => {
    const ids = ['p1', 'p2'];
    expect(readIlmuExtractReply(reply('p1', 'p2'), ids)).toHaveLength(2);
    expect(readIlmuExtractReply('```json\n' + reply('p2', 'p1') + '\n```', ids)).toHaveLength(2);
    expect(readIlmuExtractReply(reply('p1'), ids)).toBeNull();
    expect(readIlmuExtractReply(reply('p1', 'p1'), ids)).toBeNull();
    expect(readIlmuExtractReply(reply('p1', 'p3'), ids)).toBeNull();
    expect(readIlmuExtractReply(reply('p1', 'p2', 'p3'), ids)).toBeNull();
    expect(readIlmuExtractReply('I could not read these.', ids)).toBeNull();
    const wrong = JSON.stringify({
      results: [reading('p1', { categoryId: 'food' }), reading('p2')],
    });
    expect(readIlmuExtractReply(wrong, ids)).toBeNull();
  });

  it('returns the readings, within the time it is given', async () => {
    const c = mockClient();
    c.messages.create.mockResolvedValue(message(reply('p1', 'p2')));
    const x = new IlmuCaptureExtractor(asClient(c), 'ilmu-x');
    const answer = await x.extract(NOTES, { timeoutMs: 9_000 });
    expect(answer?.model).toBe('ilmu-x');
    expect(answer?.results.map((r) => r.id)).toEqual(['p1', 'p2']);
    expect(c.messages.create.mock.calls[0][1].timeout).toBe(9_000);
    await x.extract(NOTES);
    expect(c.messages.create.mock.calls[1][1].timeout).toBe(EXTRACT_TIMEOUT_MS);
    await x.extract(NOTES, { timeoutMs: 60_000 });
    expect(c.messages.create.mock.calls[2][1].timeout).toBe(EXTRACT_TIMEOUT_MS);
    await expect(x.extract([])).resolves.toEqual({ model: 'ilmu-x', results: [] });
    expect(c.messages.create).toHaveBeenCalledTimes(3);
  });

  it('a reply in the wrong shape and an error are "no answer"', async () => {
    const c = mockClient();
    const x = new IlmuCaptureExtractor(asClient(c), 'ilmu-x');
    c.messages.create.mockResolvedValueOnce(message('Sure! Here are the payments.'));
    await expect(x.extract(NOTES)).resolves.toBeNull();
    c.messages.create.mockResolvedValueOnce(message(reply('p1')));
    await expect(x.extract(NOTES)).resolves.toBeNull();
    c.messages.create.mockRejectedValueOnce(new Anthropic.RateLimitError(429, {}, 'x', headers));
    await expect(x.extract(NOTES)).resolves.toBeNull();
  });
});

describe('IlmuInsightWriter', () => {
  it('asks for the JSON shape and adds the problems on a second try', () => {
    const first = buildIlmuInsightParams('ilmu-x', INPUT);
    expect(first.messages).toHaveLength(1);
    expect(first.system).toContain('"factIdsUsed"');
    const again = buildIlmuInsightParams('ilmu-x', INPUT, ['unknown number "RM 5.00"']);
    expect(again.messages).toHaveLength(2);
    expect(again.messages[1].content).toContain('RM 5.00');
  });

  it('returns the draft, or null for a reply in the wrong shape or an error', async () => {
    const c = mockClient();
    const w = new IlmuInsightWriter(asClient(c), 'ilmu-x');
    c.messages.create.mockResolvedValueOnce(
      message('```json\n{"summary": "Short.", "factIdsUsed": ["F01", "F04"]}\n```'),
    );
    await expect(w.write(INPUT)).resolves.toEqual({
      summary: 'Short.',
      factIdsUsed: ['F01', 'F04'],
      model: 'ilmu-x',
    });
    c.messages.create.mockResolvedValueOnce(message('{"summary": 5}'));
    await expect(w.write(INPUT)).resolves.toBeNull();
    c.messages.create.mockRejectedValueOnce(new Anthropic.APIConnectionError({ message: 'x' }));
    await expect(w.write(INPUT)).resolves.toBeNull();
  });

  it('a batch is direct requests, a few at a time, keyed by custom id', async () => {
    const c = mockClient();
    let running = 0;
    let most = 0;
    c.messages.create.mockImplementation(async (params: { messages: { content: string }[] }) => {
      running += 1;
      most = Math.max(most, running);
      await new Promise((r) => setTimeout(r, 5));
      running -= 1;
      if (params.messages[0].content.includes('December')) throw new Error('boom');
      return message('{"summary": "Short.", "factIdsUsed": ["F01"]}');
    });
    const w = new IlmuInsightWriter(asClient(c), 'ilmu-x');
    const requests = Array.from({ length: 8 }, (_, i) => ({
      customId: `r${i}`,
      input: i === 5 ? { ...INPUT, month: 'December 2026' } : INPUT,
    }));
    const out = await w.writeBatch(requests);
    expect(c.messages.create).toHaveBeenCalledTimes(8);
    expect(most).toBe(ILMU_INSIGHT_CONCURRENCY);
    expect(out.size).toBe(8);
    expect(out.get('r5')).toBeNull();
    expect(out.get('r7')?.summary).toBe('Short.');
    await expect(w.writeBatch([])).resolves.toEqual(new Map());
  });
});

describe('FallbackCaptureExtractor', () => {
  const answerFor =
    (model: string) =>
    async (items: ExtractInput[], _options?: ExtractOptions): Promise<ExtractAnswer> => ({
      model,
      results: items.map((i) => reading(i.id)) as ExtractAnswer['results'],
    });
  const readers = () => {
    const main = { extract: jest.fn(answerFor('ilmu-x')) };
    const second = { extract: jest.fn(answerFor('claude-x')) };
    const x = new FallbackCaptureExtractor(main, second, 'ilmu-x');
    return { main, second, x };
  };

  it('the main reader answers and the second one is not asked', async () => {
    const { main, second, x } = readers();
    const answer = await x.extract(NOTES);
    expect(answer?.model).toBe('ilmu-x');
    expect(answer?.results).toHaveLength(2);
    expect(main.extract.mock.calls[0][1]).toEqual({ timeoutMs: MAIN_EXTRACT_TIMEOUT_MS });
    expect(second.extract).not.toHaveBeenCalled();
    await expect(x.extract([])).resolves.toEqual({ model: 'ilmu-x', results: [] });
  });

  it('the second reader gets what the main one did not answer, in the time left', async () => {
    const { main, second, x } = readers();
    main.extract.mockResolvedValueOnce(null as unknown as ExtractAnswer);
    const answer = await x.extract(NOTES);
    expect(answer?.model).toBe('claude-x');
    expect(answer?.results.map((r) => r.id)).toEqual(['p1', 'p2']);
    const [items, options] = second.extract.mock.calls[0] as unknown as [
      ExtractInput[],
      { timeoutMs: number },
    ];
    expect(items).toEqual(NOTES);
    expect(options.timeoutMs).toBeGreaterThan(EXTRACT_TIMEOUT_MS - 1_000);
    expect(options.timeoutMs).toBeLessThanOrEqual(EXTRACT_TIMEOUT_MS);

    main.extract.mockRejectedValueOnce(new Error('boom'));
    await expect(x.extract(NOTES)).resolves.toMatchObject({ model: 'claude-x' });
  });

  it('more than 10 notifications go as side-by-side requests, each with its own fallback', async () => {
    const { main, second, x } = readers();
    const many = Array.from({ length: 20 }, (_, i) => note(`n${i}`));
    main.extract.mockImplementation(async (items) =>
      items[0].id === 'n10' ? (null as unknown as ExtractAnswer) : answerFor('ilmu-x')(items),
    );
    const answer = await x.extract(many);
    expect(main.extract).toHaveBeenCalledTimes(2);
    expect(main.extract.mock.calls.map((c) => c[0].length)).toEqual([
      FALLBACK_CHUNK,
      FALLBACK_CHUNK,
    ]);
    expect(second.extract).toHaveBeenCalledTimes(1);
    expect(second.extract.mock.calls[0][0].map((i) => i.id)).toEqual(
      many.slice(10).map((i) => i.id),
    );
    expect(answer?.model).toBe('ilmu-x');
    expect(answer?.results.map((r) => r.id)).toEqual(many.map((i) => i.id));
  });

  it('answers with what it has, and with null when neither reader answered', async () => {
    const { main, second, x } = readers();
    const many = Array.from({ length: 12 }, (_, i) => note(`n${i}`));
    main.extract.mockImplementation(async (items) =>
      items.length === 2 ? (null as unknown as ExtractAnswer) : answerFor('ilmu-x')(items),
    );
    second.extract.mockResolvedValue(null as unknown as ExtractAnswer);
    expect((await x.extract(many))?.results).toHaveLength(10);
    main.extract.mockResolvedValue(null as unknown as ExtractAnswer);
    await expect(x.extract(many)).resolves.toBeNull();
  });

  it('does not start the second reader with no time left', async () => {
    const { main, second, x } = readers();
    main.extract.mockResolvedValueOnce(null as unknown as ExtractAnswer);
    await expect(x.extract(NOTES, { timeoutMs: 1_000 })).resolves.toBeNull();
    expect(main.extract.mock.calls[0][1]).toEqual({ timeoutMs: 1_000 });
    expect(second.extract).not.toHaveBeenCalled();
  });
});

describe('FallbackInsightWriter', () => {
  const writers = () => {
    const main = {
      write: jest.fn(async (): Promise<InsightDraft | null> => draft('ilmu-x')),
      writeBatch: jest.fn(),
    };
    const second = {
      write: jest.fn(async (): Promise<InsightDraft | null> => draft('claude-x')),
      writeBatch: jest.fn(),
    };
    const w = new FallbackInsightWriter(main, second);
    return { main, second, w };
  };

  it('writes with the main writer, and with the second one when it has no answer', async () => {
    const { main, second, w } = writers();
    await expect(w.write(INPUT)).resolves.toMatchObject({ model: 'ilmu-x' });
    expect(second.write).not.toHaveBeenCalled();
    main.write.mockResolvedValueOnce(null);
    await expect(w.write(INPUT)).resolves.toMatchObject({ model: 'claude-x' });
    main.write.mockRejectedValueOnce(new Error('boom'));
    await expect(w.write(INPUT)).resolves.toMatchObject({ model: 'claude-x' });
    main.write.mockResolvedValueOnce(null);
    second.write.mockResolvedValueOnce(null);
    await expect(w.write(INPUT)).resolves.toBeNull();
  });

  it('a second try after a failed check goes to the second writer first', async () => {
    const { main, second, w } = writers();
    const problems = ['unknown number "RM 5.00"'];
    await expect(w.write(INPUT, problems)).resolves.toMatchObject({ model: 'claude-x' });
    expect(second.write).toHaveBeenCalledWith(INPUT, problems);
    expect(main.write).not.toHaveBeenCalled();
    second.write.mockResolvedValueOnce(null);
    await expect(w.write(INPUT, problems)).resolves.toMatchObject({ model: 'ilmu-x' });
  });

  it('a batch sends only the unanswered requests to the second writer', async () => {
    const { main, second, w } = writers();
    const requests = ['a', 'b', 'c'].map((customId) => ({ customId, input: INPUT }));
    main.writeBatch.mockResolvedValueOnce(
      new Map<string, InsightDraft | null>([
        ['a', draft('ilmu-x')],
        ['b', null],
      ]),
    );
    second.writeBatch.mockResolvedValueOnce(new Map([['b', draft('claude-x')]]));
    const out = await w.writeBatch(requests);
    expect(second.writeBatch).toHaveBeenCalledWith(requests.slice(1));
    expect(out.get('a')?.model).toBe('ilmu-x');
    expect(out.get('b')?.model).toBe('claude-x');
    expect(out.get('c')).toBeNull();

    main.writeBatch.mockResolvedValueOnce(new Map(requests.map((r) => [r.customId, draft('i')])));
    await w.writeBatch(requests);
    expect(second.writeBatch).toHaveBeenCalledTimes(1);

    main.writeBatch.mockRejectedValueOnce(new Error('boom'));
    second.writeBatch.mockResolvedValueOnce(
      new Map(requests.map((r) => [r.customId, draft('claude-x')])),
    );
    expect((await w.writeBatch(requests)).get('c')?.model).toBe('claude-x');
  });
});

describe('AiModule with ILMU', () => {
  async function resolve(env: Record<string, string>) {
    const mod = await Test.createTestingModule({
      imports: [AppConfigModule.forRoot(AppConfig.fromEnv(env)), AiModule],
    }).compile();
    return { extractor: mod.get(CAPTURE_EXTRACTOR), writer: mod.get(INSIGHT_WRITER) };
  }

  it('ILMU is the main provider and Claude the fallback when both keys are set', async () => {
    const both = await resolve({ ILMU_API_KEY: 'sk-ilmu', ANTHROPIC_API_KEY: 'sk-ant' });
    expect(both.extractor).toBeInstanceOf(FallbackCaptureExtractor);
    expect(both.writer).toBeInstanceOf(FallbackInsightWriter);
    const alone = await resolve({ ILMU_API_KEY: 'sk-ilmu' });
    expect(alone.extractor).toBeInstanceOf(IlmuCaptureExtractor);
    expect(alone.writer).toBeInstanceOf(IlmuInsightWriter);
  });
});
