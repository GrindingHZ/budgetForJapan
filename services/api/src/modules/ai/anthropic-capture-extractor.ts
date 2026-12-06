import Anthropic from '@anthropic-ai/sdk';
import { zodOutputFormat } from '@anthropic-ai/sdk/helpers/zod';
import { Logger } from '@nestjs/common';
import { z } from 'zod';
import { CategoryType, defaultCategoriesOfType } from '../categories/categories.rules';
import {
  COUNTERPARTY_KINDS,
  type CaptureExtractor,
  type ExtractAnswer,
  type ExtractInput,
  type ExtractOptions,
} from './ai.types';
import { classifyAiError, errorStatus, logAiCall } from './anthropic-call';
import { EXTRACT_SYSTEM_PROMPT } from './prompts';

/** TR-AI-14: Haiku, low effort, one call per batch of up to 20 notifications. */
export const EXTRACT_MAX_TOKENS = 4096;
export const EXTRACT_TIMEOUT_MS = 25_000;

const idsOf = (type: CategoryType) =>
  defaultCategoriesOfType(type).map((c) => c.id) as [string, ...string[]];

const common = {
  id: z.string(),
  isPayment: z.boolean(),
  amountSen: z.number().int().nullable(),
  counterparty: z.string().nullable(),
  counterpartyKind: z.enum(COUNTERPARTY_KINDS),
  confidence: z.number(),
};

/**
 * BR-AIX-03: one reading per notification, a union on `type`, so categoryId is always a
 * default id of that type or null.
 */
export function extractSchema() {
  return z.object({
    results: z.array(
      z.discriminatedUnion('type', [
        z.object({
          ...common,
          type: z.literal('spent'),
          categoryId: z.enum(idsOf('spent')).nullable(),
        }),
        z.object({
          ...common,
          type: z.literal('received'),
          categoryId: z.enum(idsOf('received')).nullable(),
        }),
        z.object({ ...common, type: z.null(), categoryId: z.null() }),
      ]),
    ),
  });
}

/** BR-AIX-02: the masked notifications only, no user id. No temperature/top_p/top_k (TR-AI-02). */
export function buildExtractParams(model: string, items: ExtractInput[]) {
  return {
    model,
    max_tokens: EXTRACT_MAX_TOKENS,
    output_config: { effort: 'low' as const, format: zodOutputFormat(extractSchema()) },
    system: EXTRACT_SYSTEM_PROMPT,
    messages: [
      {
        role: 'user' as const,
        content: JSON.stringify({
          notifications: items.map((i) => ({
            id: i.id,
            app: i.app,
            title: i.title,
            text: i.text,
            postedAt: i.postedAt,
          })),
        }),
      },
    ],
  };
}

/** Claude Haiku payment reader (spec 14.1). */
export class AnthropicCaptureExtractor implements CaptureExtractor {
  private readonly logger = new Logger(AnthropicCaptureExtractor.name);

  constructor(
    private readonly client: Anthropic,
    private readonly model: string,
  ) {}

  async extract(
    items: ExtractInput[],
    options: ExtractOptions = {},
  ): Promise<ExtractAnswer | null> {
    if (items.length === 0) return { model: this.model, results: [] };
    const started = Date.now();
    const base = { model: this.model, purpose: 'capture_extract' as const, items: items.length };
    try {
      // The budget covers the SDK's own retries too (maxRetries 2 on the client).
      const timeout = Math.min(EXTRACT_TIMEOUT_MS, options.timeoutMs ?? EXTRACT_TIMEOUT_MS);
      const res = await this.client.messages.parse(buildExtractParams(this.model, items), {
        timeout,
        signal: AbortSignal.timeout(timeout),
      });
      const tokens = { inputTokens: res.usage.input_tokens, outputTokens: res.usage.output_tokens };
      const log = (outcome: 'ok' | 'refusal' | 'unparsed') =>
        logAiCall(this.logger, { ...base, ...tokens, durationMs: Date.now() - started, outcome });
      // TR-AI-03: a refusal is checked before the content is read.
      if (res.stop_reason === 'refusal') {
        log('refusal');
        return null;
      }
      if (!res.parsed_output) {
        log('unparsed');
        return null;
      }
      log('ok');
      return { model: res.model || this.model, results: res.parsed_output.results };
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
}
