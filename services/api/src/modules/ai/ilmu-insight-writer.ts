import Anthropic from '@anthropic-ai/sdk';
import { Logger } from '@nestjs/common';
import type {
  InsightBatchRequest,
  InsightDraft,
  InsightWriter,
  InsightWriterInput,
} from './ai.types';
import { classifyAiError, errorStatus, logAiCall } from './anthropic-call';
import {
  INSIGHT_MAX_TOKENS,
  InsightAnswerSchema,
  insightUserMessage,
} from './anthropic-insight-writer';
import { jsonFromReply, replyText } from './ilmu-call';
import { INSIGHT_SYSTEM_PROMPT, insightRetryMessage } from './prompts';

/** One summary may take this long, reasoning included. */
export const ILMU_INSIGHT_TIMEOUT_MS = 60_000;
/** ILMU has no Message Batches for this endpoint: a "batch" is direct requests, a few at a time. */
export const ILMU_INSIGHT_CONCURRENCY = 3;

export const ILMU_INSIGHT_SHAPE = `Reply with one JSON object and nothing else: no markdown, no words before or after it.
{"summary": string, "factIdsUsed": [string]}`;

export function buildIlmuInsightParams(
  model: string,
  input: InsightWriterInput,
  problems: string[] = [],
): Anthropic.Messages.MessageCreateParamsNonStreaming {
  const messages: Anthropic.Messages.MessageParam[] = [
    { role: 'user', content: insightUserMessage(input) },
  ];
  if (problems.length > 0) messages.push({ role: 'user', content: insightRetryMessage(problems) });
  return {
    model,
    max_tokens: INSIGHT_MAX_TOKENS,
    system: `${INSIGHT_SYSTEM_PROMPT}\n\n${ILMU_INSIGHT_SHAPE}`,
    messages,
  };
}

/** ILMU insight writer: the main writer when ILMU_API_KEY is set. */
export class IlmuInsightWriter implements InsightWriter {
  private readonly logger = new Logger(IlmuInsightWriter.name);

  constructor(
    private readonly client: Anthropic,
    private readonly model: string,
  ) {}

  async write(input: InsightWriterInput, problems: string[] = []): Promise<InsightDraft | null> {
    const started = Date.now();
    const base = { model: this.model, purpose: 'insight_direct' as const, items: 1 };
    try {
      const res = await this.client.messages.create(
        buildIlmuInsightParams(this.model, input, problems),
        { timeout: ILMU_INSIGHT_TIMEOUT_MS },
      );
      const tokens = { inputTokens: res.usage.input_tokens, outputTokens: res.usage.output_tokens };
      const parsed = InsightAnswerSchema.safeParse(jsonFromReply(replyText(res)));
      logAiCall(this.logger, {
        ...base,
        ...tokens,
        durationMs: Date.now() - started,
        outcome: parsed.success ? 'ok' : 'unparsed',
      });
      if (!parsed.success) return null;
      return {
        summary: parsed.data.summary,
        factIdsUsed: parsed.data.factIdsUsed,
        model: this.model,
      };
    } catch (err) {
      logAiCall(this.logger, {
        ...base,
        inputTokens: 0,
        outputTokens: 0,
        durationMs: Date.now() - started,
        outcome: classifyAiError(err),
        status: errorStatus(err),
      });
      return null;
    }
  }

  /** Direct requests, ILMU_INSIGHT_CONCURRENCY at a time. A request with no answer is left out. */
  async writeBatch(requests: InsightBatchRequest[]): Promise<Map<string, InsightDraft | null>> {
    const out = new Map<string, InsightDraft | null>();
    let next = 0;
    const worker = async () => {
      while (next < requests.length) {
        const r = requests[next++];
        out.set(r.customId, await this.write(r.input));
      }
    };
    await Promise.all(
      Array.from({ length: Math.min(ILMU_INSIGHT_CONCURRENCY, requests.length) }, worker),
    );
    return out;
  }
}
