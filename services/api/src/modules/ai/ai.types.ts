import type { CategoryType } from '../categories/categories.rules';

/**
 * AI ports (TR-AI-01). Only the Anthropic implementations import @anthropic-ai/sdk; every
 * other module depends on these interfaces through the injection tokens below.
 */

export const CATEGORY_GUESSER = Symbol('CATEGORY_GUESSER');
export const INSIGHT_WRITER = Symbol('INSIGHT_WRITER');
/** The one SDK client (TR-AI-04), or null when AI_PROVIDER=fake. */
export const ANTHROPIC_CLIENT = Symbol('ANTHROPIC_CLIENT');
/** Message Batch poll interval in ms (TR-AI-10: 5 minutes). Overridden in tests. */
export const AI_BATCH_POLL_MS = Symbol('AI_BATCH_POLL_MS');
export const DEFAULT_BATCH_POLL_MS = 5 * 60 * 1000;

/** One raw guess as the model returned it. Callers validate it (TR-AI-08). */
export interface RawCategoryGuess {
  key: string;
  categoryId: string;
  confidence: number;
}

export interface CategoryGuessAnswer {
  model: string;
  results: RawCategoryGuess[];
}

export interface CategoryGuesser {
  /**
   * One request for up to 50 business keys of one type (TR-AI-07). Only the cleaned keys and
   * the type are sent (BR-AIG-02). null = no answer (error, timeout, refusal); never throws.
   */
  guess(type: CategoryType, keys: string[]): Promise<CategoryGuessAnswer | null>;
}

/** A fact as sent to the AI (TR-AI-13): display holds the exact strings it may use. */
export interface AiFact {
  id: string;
  priority: number;
  text: string;
  display: string[];
}

/** Everything the insight writer receives (BR-INS-02): a month label and the facts. */
export interface InsightWriterInput {
  /** Month label as the app shows it, e.g. "November 2026". */
  month: string;
  facts: AiFact[];
}

export interface InsightDraft {
  summary: string;
  factIdsUsed: string[];
  model: string;
}

export interface InsightBatchRequest {
  /** insight:<userId>:<YYYY-MM> (TR-AI-10). */
  customId: string;
  input: InsightWriterInput;
}

export interface InsightWriter {
  /**
   * One direct request (the retry path, TR-AI-11). `problems` adds the retry message listing
   * what the previous answer broke. null = no answer; never throws.
   */
  write(input: InsightWriterInput, problems?: string[]): Promise<InsightDraft | null>;
  /**
   * All requests as one Message Batch (TR-AI-10). Results are keyed by custom id; a missing
   * or null entry means that request got no usable answer. Never throws.
   */
  writeBatch(requests: InsightBatchRequest[]): Promise<Map<string, InsightDraft | null>>;
}

/** Outcome names used in the per-call log line (TR-AI-05). */
export type AiOutcome =
  | 'ok'
  | 'refusal'
  | 'unparsed'
  | 'rate_limited'
  | 'timeout'
  | 'api_error'
  | 'connection_error'
  | 'error';
