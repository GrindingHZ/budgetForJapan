import Anthropic from '@anthropic-ai/sdk';
import { zodOutputFormat } from '@anthropic-ai/sdk/helpers/zod';
import { Logger } from '@nestjs/common';
import { z } from 'zod';
import { CategoryType, defaultCategoriesOfType } from '../categories/categories.rules';
import type { CategoryGuessAnswer, CategoryGuesser } from './ai.types';
import { classifyAiError, errorStatus, logAiCall } from './anthropic-call';
import { guessSystemPrompt } from './prompts';

/** TR-AI-06: classification, low effort, small output, 8 s per lookup. */
export const GUESS_MAX_TOKENS = 2048;
export const GUESS_TIMEOUT_MS = 8_000;

/** TR-AI-07 schema: categoryId is an enum of the default canonical ids of that type. */
export function guessSchema(type: CategoryType) {
  const ids = defaultCategoriesOfType(type).map((c) => c.id) as [string, ...string[]];
  return z.object({
    results: z.array(
      z.object({ key: z.string(), categoryId: z.enum(ids), confidence: z.number() }),
    ),
  });
}

/**
 * The request body. BR-AIG-02: only the cleaned keys and Spent/Received; never raw text,
 * amounts, times, user ids or person names. No temperature/top_p/top_k (TR-AI-02).
 */
export function buildGuessParams(model: string, type: CategoryType, keys: string[]) {
  return {
    model,
    max_tokens: GUESS_MAX_TOKENS,
    output_config: { effort: 'low' as const, format: zodOutputFormat(guessSchema(type)) },
    system: guessSystemPrompt(type),
    messages: [{ role: 'user' as const, content: JSON.stringify({ type, shops: keys }) }],
  };
}

/** Claude Haiku category guesser (spec 14.1). */
export class AnthropicCategoryGuesser implements CategoryGuesser {
  private readonly logger = new Logger(AnthropicCategoryGuesser.name);

  constructor(
    private readonly client: Anthropic,
    private readonly model: string,
  ) {}

  async guess(type: CategoryType, keys: string[]): Promise<CategoryGuessAnswer | null> {
    if (keys.length === 0) return { model: this.model, results: [] };
    const started = Date.now();
    const base = { model: this.model, purpose: 'category_guess' as const, items: keys.length };
    try {
      // The 8 s budget covers the SDK's own retries too (maxRetries 2 on the client).
      const res = await this.client.messages.parse(buildGuessParams(this.model, type, keys), {
        timeout: GUESS_TIMEOUT_MS,
        signal: AbortSignal.timeout(GUESS_TIMEOUT_MS),
      });
      const tokens = { inputTokens: res.usage.input_tokens, outputTokens: res.usage.output_tokens };
      // TR-AI-03: a refusal is checked before the content is read.
      if (res.stop_reason === 'refusal') {
        logAiCall(this.logger, {
          ...base,
          ...tokens,
          durationMs: Date.now() - started,
          outcome: 'refusal',
        });
        return null;
      }
      if (!res.parsed_output) {
        logAiCall(this.logger, {
          ...base,
          ...tokens,
          durationMs: Date.now() - started,
          outcome: 'unparsed',
        });
        return null;
      }
      logAiCall(this.logger, {
        ...base,
        ...tokens,
        durationMs: Date.now() - started,
        outcome: 'ok',
      });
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
