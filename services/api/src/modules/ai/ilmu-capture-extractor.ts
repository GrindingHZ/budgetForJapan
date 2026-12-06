import Anthropic from '@anthropic-ai/sdk';
import { Logger } from '@nestjs/common';
import { defaultCategoriesOfType } from '../categories/categories.rules';
import type { CaptureExtractor, ExtractAnswer, ExtractInput, ExtractOptions } from './ai.types';
import { classifyAiError, errorStatus, logAiCall } from './anthropic-call';
import { EXTRACT_TIMEOUT_MS, extractSchema } from './anthropic-capture-extractor';
import { jsonFromReply, replyText } from './ilmu-call';
import { EXTRACT_SYSTEM_PROMPT } from './prompts';

/** Room for the model's reasoning, which ILMU counts as output, on top of 20 readings. */
export const ILMU_EXTRACT_MAX_TOKENS = 8192;

const ids = (type: 'spent' | 'received') =>
  defaultCategoriesOfType(type)
    .map((c) => `"${c.id}"`)
    .join(', ');

/**
 * The answer's shape, in words: ILMU does not enforce a schema, so the prompt states it and
 * extractSchema() checks the reply.
 */
export const ILMU_EXTRACT_SHAPE = `Reply with one JSON object and nothing else: no markdown, no words before or after it.
{"results": [{"id": string, "isPayment": boolean, "type": "spent" | "received" | null, "amountSen": integer | null, "counterparty": string | null, "counterpartyKind": "business" | "person" | "own_account" | "unknown", "categoryId": string | null, "confidence": number}]}
- "results" has exactly one entry for every notification.
- When isPayment is false: type, amountSen, counterparty and categoryId are null and counterpartyKind is "unknown".
- categoryId for "spent" is one of ${ids('spent')}, or null.
- categoryId for "received" is one of ${ids('received')}, or null.`;

/** BR-AIX-02: the same masked notifications the Claude reader sends, no user id. */
export function buildIlmuExtractParams(
  model: string,
  items: ExtractInput[],
): Anthropic.Messages.MessageCreateParamsNonStreaming {
  return {
    model,
    max_tokens: ILMU_EXTRACT_MAX_TOKENS,
    system: `${EXTRACT_SYSTEM_PROMPT}\n\n${ILMU_EXTRACT_SHAPE}`,
    messages: [
      {
        role: 'user',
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

/**
 * The reply as readings, or null when it is not the asked shape or does not answer every
 * notification exactly once. A null answer goes to the fallback reader.
 */
export function readIlmuExtractReply(
  text: string,
  sentIds: string[],
): ExtractAnswer['results'] | null {
  const parsed = extractSchema().safeParse(jsonFromReply(text));
  if (!parsed.success) return null;
  const results = parsed.data.results;
  const answered = new Set(results.map((r) => r.id));
  if (results.length !== sentIds.length || answered.size !== sentIds.length) return null;
  if (!sentIds.every((id) => answered.has(id))) return null;
  return results;
}

/** ILMU payment reader: the main reader when ILMU_API_KEY is set. */
export class IlmuCaptureExtractor implements CaptureExtractor {
  private readonly logger = new Logger(IlmuCaptureExtractor.name);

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
      const timeout = Math.min(EXTRACT_TIMEOUT_MS, options.timeoutMs ?? EXTRACT_TIMEOUT_MS);
      const res = await this.client.messages.create(buildIlmuExtractParams(this.model, items), {
        timeout,
        signal: AbortSignal.timeout(timeout),
      });
      const tokens = { inputTokens: res.usage.input_tokens, outputTokens: res.usage.output_tokens };
      const results = readIlmuExtractReply(
        replyText(res),
        items.map((i) => i.id),
      );
      logAiCall(this.logger, {
        ...base,
        ...tokens,
        durationMs: Date.now() - started,
        outcome: results ? 'ok' : 'unparsed',
      });
      return results ? { model: this.model, results } : null;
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
