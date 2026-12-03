import Anthropic from '@anthropic-ai/sdk';
import { Logger } from '@nestjs/common';
import type { AiOutcome } from './ai.types';

/**
 * Maps an SDK error to a log outcome, most specific first (TR-AI-04). In the TypeScript SDK
 * the connection, timeout and abort errors extend APIError, so they are checked first.
 */
export function classifyAiError(err: unknown): AiOutcome {
  if (err instanceof Anthropic.RateLimitError) return 'rate_limited';
  // Our own 8 s deadline aborts the request (APIUserAbortError) like an SDK timeout.
  if (
    err instanceof Anthropic.APIConnectionTimeoutError ||
    err instanceof Anthropic.APIUserAbortError
  ) {
    return 'timeout';
  }
  if (err instanceof Anthropic.APIConnectionError) return 'connection_error';
  if (err instanceof Anthropic.APIError) return 'api_error';
  return 'error';
}

export interface AiCallLog {
  model: string;
  purpose: 'capture_extract' | 'insight_direct' | 'insight_batch';
  inputTokens: number;
  outputTokens: number;
  durationMs: number;
  outcome: AiOutcome;
  /** Number of notifications or requests in the call. */
  items: number;
  /** HTTP status of an API error, when there is one. */
  status?: number;
}

/**
 * One log line per AI call (TR-AI-05): model, purpose, token counts, duration and outcome.
 * Never the prompt or the answer text.
 */
export function logAiCall(logger: Logger, entry: AiCallLog): void {
  if (entry.outcome === 'ok') logger.log({ msg: 'ai_call', ...entry });
  else logger.warn({ msg: 'ai_call', ...entry });
}

export function errorStatus(err: unknown): number | undefined {
  return err instanceof Anthropic.APIError && typeof err.status === 'number'
    ? err.status
    : undefined;
}
