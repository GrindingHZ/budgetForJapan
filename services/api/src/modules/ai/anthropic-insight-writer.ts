import Anthropic from '@anthropic-ai/sdk';
import { betaZodOutputFormat } from '@anthropic-ai/sdk/helpers/beta/zod';
import { zodOutputFormat } from '@anthropic-ai/sdk/helpers/zod';
import { Logger } from '@nestjs/common';
import { z } from 'zod';
import type {
  InsightBatchRequest,
  InsightDraft,
  InsightWriter,
  InsightWriterInput,
} from './ai.types';
import { classifyAiError, errorStatus, logAiCall } from './anthropic-call';
import { INSIGHT_SYSTEM_PROMPT, insightRetryMessage } from './prompts';

/** TR-AI-09: Opus, medium effort, max_tokens 16000. */
export const INSIGHT_MAX_TOKENS = 16_000;
/** TR-AI-11: server-side refusal fallback on the direct retry (batches do not accept it). */
export const SERVER_SIDE_FALLBACK_BETA = 'server-side-fallback-2026-07-01';
/** Consecutive failed polls tolerated before the batch is given up (each already retried). */
export const MAX_POLL_ERRORS = 3;

export const InsightAnswerSchema = z.object({
  summary: z.string(),
  factIdsUsed: z.array(z.string()),
});

const answerFormat = zodOutputFormat(InsightAnswerSchema);

/**
 * BR-INS-02: the user message holds only the month label and the facts (ids, priority, text
 * and display strings). No payments, raw text, person names, user name or id.
 */
export function insightUserMessage(input: InsightWriterInput): string {
  return JSON.stringify({
    month: input.month,
    facts: input.facts.map((f) => ({
      id: f.id,
      priority: f.priority,
      text: f.text,
      display: f.display,
    })),
  });
}

/** Params of one Message Batch request (TR-AI-10). Batches take a plain JSON schema format. */
export function buildInsightBatchParams(
  model: string,
  input: InsightWriterInput,
): Anthropic.Messages.MessageCreateParamsNonStreaming {
  return {
    model,
    max_tokens: INSIGHT_MAX_TOKENS,
    output_config: {
      effort: 'medium',
      format: { type: answerFormat.type, schema: answerFormat.schema },
    },
    system: INSIGHT_SYSTEM_PROMPT,
    messages: [{ role: 'user', content: insightUserMessage(input) }],
  };
}

/** Params of the direct retry (TR-AI-11): same model, problems message, refusal fallback. */
export function buildInsightDirectParams(
  model: string,
  input: InsightWriterInput,
  problems: string[] = [],
) {
  const messages: Anthropic.Beta.BetaMessageParam[] = [
    { role: 'user', content: insightUserMessage(input) },
  ];
  if (problems.length > 0) messages.push({ role: 'user', content: insightRetryMessage(problems) });
  return {
    model,
    max_tokens: INSIGHT_MAX_TOKENS,
    betas: [SERVER_SIDE_FALLBACK_BETA],
    fallbacks: 'default' as const,
    output_config: { effort: 'medium' as const, format: betaZodOutputFormat(InsightAnswerSchema) },
    system: INSIGHT_SYSTEM_PROMPT,
    messages,
  };
}

/** Reads one batch result: anything but a parsed, non-refused success is "no answer". */
export function readBatchResult(
  result: Anthropic.Messages.MessageBatchResult,
): InsightDraft | null {
  if (result.type !== 'succeeded') return null;
  const message = result.message;
  // TR-AI-03: refusal first.
  if (message.stop_reason === 'refusal') return null;
  const text = message.content.find((b): b is Anthropic.Messages.TextBlock => b.type === 'text');
  if (!text) return null;
  try {
    const parsed = answerFormat.parse(text.text);
    return { summary: parsed.summary, factIdsUsed: parsed.factIdsUsed, model: message.model };
  } catch {
    return null;
  }
}

const defaultSleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

/** Claude Opus insight writer (spec 14.2). */
export class AnthropicInsightWriter implements InsightWriter {
  private readonly logger = new Logger(AnthropicInsightWriter.name);

  constructor(
    private readonly client: Anthropic,
    private readonly model: string,
    private readonly pollMs: number,
    private readonly sleep: (ms: number) => Promise<void> = defaultSleep,
  ) {}

  async write(input: InsightWriterInput, problems: string[] = []): Promise<InsightDraft | null> {
    const started = Date.now();
    const base = { model: this.model, purpose: 'insight_direct' as const, items: 1 };
    try {
      const res = await this.client.beta.messages.parse(
        buildInsightDirectParams(this.model, input, problems),
      );
      const tokens = { inputTokens: res.usage.input_tokens, outputTokens: res.usage.output_tokens };
      const durationMs = Date.now() - started;
      if (res.stop_reason === 'refusal') {
        logAiCall(this.logger, { ...base, ...tokens, durationMs, outcome: 'refusal' });
        return null;
      }
      if (!res.parsed_output) {
        logAiCall(this.logger, { ...base, ...tokens, durationMs, outcome: 'unparsed' });
        return null;
      }
      logAiCall(this.logger, { ...base, ...tokens, durationMs, outcome: 'ok' });
      return {
        summary: res.parsed_output.summary,
        factIdsUsed: res.parsed_output.factIdsUsed,
        model: res.model || this.model,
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

  async writeBatch(requests: InsightBatchRequest[]): Promise<Map<string, InsightDraft | null>> {
    const out = new Map<string, InsightDraft | null>();
    if (requests.length === 0) return out;
    const started = Date.now();
    const usage = { inputTokens: 0, outputTokens: 0 };
    const base = { model: this.model, purpose: 'insight_batch' as const, items: requests.length };
    try {
      let batch = await this.client.messages.batches.create({
        requests: requests.map((r) => ({
          custom_id: r.customId,
          params: buildInsightBatchParams(this.model, r.input),
        })),
      });
      let pollErrors = 0;
      while (batch.processing_status !== 'ended') {
        await this.sleep(this.pollMs);
        try {
          batch = await this.client.messages.batches.retrieve(batch.id);
          pollErrors = 0;
        } catch (err) {
          pollErrors += 1;
          if (pollErrors >= MAX_POLL_ERRORS) throw err;
        }
      }
      const wanted = new Set(requests.map((r) => r.customId));
      // TR-AI-10: results arrive in any order; read them by custom_id, never by position.
      for await (const item of await this.client.messages.batches.results(batch.id)) {
        if (!wanted.has(item.custom_id)) continue;
        if (item.result.type === 'succeeded') {
          usage.inputTokens += item.result.message.usage.input_tokens;
          usage.outputTokens += item.result.message.usage.output_tokens;
        }
        out.set(item.custom_id, readBatchResult(item.result));
      }
      const answered = [...out.values()].filter((d) => d !== null).length;
      logAiCall(this.logger, {
        ...base,
        ...usage,
        durationMs: Date.now() - started,
        outcome: answered === requests.length ? 'ok' : 'unparsed',
      });
    } catch (err) {
      logAiCall(this.logger, {
        ...base,
        ...usage,
        durationMs: Date.now() - started,
        outcome: classifyAiError(err),
        status: errorStatus(err),
      });
    }
    return out;
  }
}
