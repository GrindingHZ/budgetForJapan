import type {
  InsightBatchRequest,
  InsightDraft,
  InsightWriter,
  InsightWriterInput,
} from './ai.types';
import { FAKE_MODEL } from './fake-category-guesser';

/**
 * Deterministic writer for local runs and tests (no ANTHROPIC_API_KEY). It links the two facts
 * with the highest priority using only their display strings, so the result passes
 * validateSummary (TR-AI-12). Fewer than two facts with display values → no answer.
 */
export class FakeInsightWriter implements InsightWriter {
  async write(input: InsightWriterInput): Promise<InsightDraft | null> {
    return fakeSummary(input);
  }

  async writeBatch(requests: InsightBatchRequest[]): Promise<Map<string, InsightDraft | null>> {
    return new Map(requests.map((r) => [r.customId, fakeSummary(r.input)]));
  }
}

export function fakeSummary(input: InsightWriterInput): InsightDraft | null {
  const top = [...input.facts]
    .filter((f) => f.display.length > 0)
    .sort((a, b) => a.priority - b.priority)
    .slice(0, 2);
  if (top.length < 2) return null;
  const [a, b] = top;
  return {
    summary:
      `In ${input.month} one of the main figures was ${a.display[0]}, and it sits next to ` +
      `${b.display[0]} in another part of the month. Both figures come from the facts listed below.`,
    factIdsUsed: [a.id, b.id],
    model: FAKE_MODEL,
  };
}
