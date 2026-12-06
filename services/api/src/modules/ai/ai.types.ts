import type { CategoryType } from '../categories/categories.rules';

/**
 * AI ports (TR-AI-01). Only the Anthropic and ILMU implementations import @anthropic-ai/sdk; every
 * other module depends on these interfaces through the injection tokens below.
 */

export const CAPTURE_EXTRACTOR = Symbol('CAPTURE_EXTRACTOR');
export const INSIGHT_WRITER = Symbol('INSIGHT_WRITER');
/** The one SDK client, or null without ANTHROPIC_API_KEY. */
export const ANTHROPIC_CLIENT = Symbol('ANTHROPIC_CLIENT');
/** The same SDK pointed at ILMU's endpoint, or null without ILMU_API_KEY. */
export const ILMU_CLIENT = Symbol('ILMU_CLIENT');
/** Message Batch poll interval in ms (TR-AI-10: 5 minutes). Overridden in tests. */
export const AI_BATCH_POLL_MS = Symbol('AI_BATCH_POLL_MS');
export const DEFAULT_BATCH_POLL_MS = 5 * 60 * 1000;

export const COUNTERPARTY_KINDS = ['business', 'person', 'own_account', 'unknown'] as const;
export type CounterpartyKind = (typeof COUNTERPARTY_KINDS)[number];

/** One notification as sent to the AI (BR-AIX-02: the phone already masked the holder's names). */
export interface ExtractInput {
  id: string;
  app: string;
  title: string | null;
  text: string;
  postedAt: string | null;
}

/**
 * One reading as the model returned it. Callers validate it (BR-AIX-03). No currency: the
 * API derives it (ADR 0025).
 */
export interface RawExtraction {
  id: string;
  isPayment: boolean;
  type: CategoryType | null;
  amountSen: number | null;
  counterparty: string | null;
  counterpartyKind: CounterpartyKind;
  categoryId: string | null;
  confidence: number;
}

export interface ExtractAnswer {
  model: string;
  results: RawExtraction[];
}

export interface ExtractOptions {
  /** The longest this call may take, when that is less than the reader's own limit. */
  timeoutMs?: number;
}

export interface CaptureExtractor {
  /** One request for up to 20 notifications (TR-AI-14). null = no answer; never throws. */
  extract(items: ExtractInput[], options?: ExtractOptions): Promise<ExtractAnswer | null>;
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
  /** insight_<userId>_<YYYYMM> (TR-AI-10). */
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
