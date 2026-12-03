import type { Fact } from './facts.rules';

/** BR-INS-04: the template summary uses the top 3 facts by priority. */
export const TEMPLATE_FACTS = 3;

/** Plain summary built from the same facts when the AI text fails twice (BR-INS-04). */
export function templateSummary(facts: Pick<Fact, 'priority' | 'text'>[]): string {
  return [...facts]
    .sort((a, b) => a.priority - b.priority)
    .slice(0, TEMPLATE_FACTS)
    .map((f) => `${f.text.charAt(0).toUpperCase()}${f.text.slice(1)}.`)
    .join(' ');
}

/**
 * TR-AI-10: Message Batch custom_id = insight_<userId>_<YYYYMM>. The Batch API only accepts
 * ^[a-zA-Z0-9_-]{1,64}$, so the month loses its dash and ':' is not a separator.
 */
export function insightCustomId(userId: string, month: string): string {
  return `insight_${userId}_${month.replace('-', '')}`;
}

export function parseInsightCustomId(customId: string): { userId: string; month: string } | null {
  const m = /^insight_([0-9a-f-]{36})_(\d{4})(0[1-9]|1[0-2])$/.exec(customId);
  return m ? { userId: m[1], month: `${m[2]}-${m[3]}` } : null;
}

/** The part of a fact the user sees; used to tell whether facts changed (BR-INS-06). */
function visible(facts: Pick<Fact, 'id' | 'text' | 'display'>[]): string {
  return JSON.stringify(
    [...facts]
      .map((f) => ({ id: f.id, text: f.text, display: f.display }))
      .sort((a, b) => a.id.localeCompare(b.id)),
  );
}

/** BR-INS-06: "Written before later changes" when any fact differs from the stored ones. */
export function factsChanged(
  stored: Pick<Fact, 'id' | 'text' | 'display'>[],
  live: Pick<Fact, 'id' | 'text' | 'display'>[],
): boolean {
  return visible(stored) !== visible(live);
}

/** The facts as sent to the AI (TR-AI-13): no internal fields. */
export function toAiFacts(
  facts: Fact[],
): { id: string; priority: number; text: string; display: string[] }[] {
  return facts.map((f) => ({ id: f.id, priority: f.priority, text: f.text, display: f.display }));
}
