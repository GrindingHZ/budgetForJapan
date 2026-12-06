import { Logger } from '@nestjs/common';
import type {
  CaptureExtractor,
  ExtractAnswer,
  ExtractInput,
  ExtractOptions,
  InsightBatchRequest,
  InsightDraft,
  InsightWriter,
  InsightWriterInput,
} from './ai.types';
import { EXTRACT_TIMEOUT_MS } from './anthropic-capture-extractor';

/**
 * Notifications per request when there is a fallback. Two requests of 10 run side by side, so
 * each finishes early enough for the fallback to read the same 10 inside the 25 s limit.
 */
export const FALLBACK_CHUNK = 10;
/** The main reader's share of the limit; the fallback gets what is left. */
export const MAIN_EXTRACT_TIMEOUT_MS = 12_000;
/** With less time than this left, the fallback is not tried. */
export const MIN_FALLBACK_MS = 2_000;

function chunks<T>(items: T[], size: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < items.length; i += size) out.push(items.slice(i, i + size));
  return out;
}

/**
 * The main payment reader, with a second reader for what the main one does not answer (an
 * error, a timeout, a reply in the wrong shape). null only when neither answered anything.
 */
export class FallbackCaptureExtractor implements CaptureExtractor {
  private readonly logger = new Logger(FallbackCaptureExtractor.name);

  constructor(
    private readonly main: CaptureExtractor,
    private readonly fallback: CaptureExtractor,
    private readonly mainModel: string,
  ) {}

  async extract(
    items: ExtractInput[],
    options: ExtractOptions = {},
  ): Promise<ExtractAnswer | null> {
    if (items.length === 0) return { model: this.mainModel, results: [] };
    const budget = Math.min(EXTRACT_TIMEOUT_MS, options.timeoutMs ?? EXTRACT_TIMEOUT_MS);
    const answers = await Promise.all(
      chunks(items, FALLBACK_CHUNK).map((c) => this.one(c, budget)),
    );
    const answered = answers.filter((a): a is ExtractAnswer => a !== null);
    if (answered.length === 0) return null;
    // Unanswered notifications are left out; the phone asks for them again later.
    return {
      model: answered.find((a) => a.model === this.mainModel)?.model ?? answered[0].model,
      results: answered.flatMap((a) => a.results),
    };
  }

  private async one(items: ExtractInput[], budget: number): Promise<ExtractAnswer | null> {
    const started = Date.now();
    const first = await this.main
      .extract(items, { timeoutMs: Math.min(budget, MAIN_EXTRACT_TIMEOUT_MS) })
      .catch(() => null);
    if (first) return first;
    const left = budget - (Date.now() - started);
    const tried = left >= MIN_FALLBACK_MS;
    this.logger.warn({
      msg: 'ai_fallback',
      purpose: 'capture_extract',
      items: items.length,
      tried,
    });
    if (!tried) return null;
    return this.fallback.extract(items, { timeoutMs: left }).catch(() => null);
  }
}

/**
 * The main insight writer, with a second writer for the requests the main one does not answer.
 * A second try after an answer failed the checks goes to the second writer first: the main
 * one has had its turn, and that try is the last before the template summary.
 */
export class FallbackInsightWriter implements InsightWriter {
  private readonly logger = new Logger(FallbackInsightWriter.name);

  constructor(
    private readonly main: InsightWriter,
    private readonly fallback: InsightWriter,
  ) {}

  async write(input: InsightWriterInput, problems: string[] = []): Promise<InsightDraft | null> {
    const [first, second] =
      problems.length > 0 ? [this.fallback, this.main] : [this.main, this.fallback];
    const draft = await first.write(input, problems).catch(() => null);
    if (draft) return draft;
    this.logger.warn({ msg: 'ai_fallback', purpose: 'insight_direct', items: 1, tried: true });
    return second.write(input, problems).catch(() => null);
  }

  async writeBatch(requests: InsightBatchRequest[]): Promise<Map<string, InsightDraft | null>> {
    const none = new Map<string, InsightDraft | null>();
    const out = await this.main.writeBatch(requests).catch(() => none);
    const missing = requests.filter((r) => !out.get(r.customId));
    if (missing.length === 0) return out;
    this.logger.warn({
      msg: 'ai_fallback',
      purpose: 'insight_batch',
      items: missing.length,
      tried: true,
    });
    const rest = await this.fallback.writeBatch(missing).catch(() => none);
    const merged = new Map(out);
    for (const r of missing) merged.set(r.customId, rest.get(r.customId) ?? null);
    return merged;
  }
}
