import {
  averageSen,
  formatCount,
  formatMoney,
  formatMoneySen,
  formatPct,
  monthLabel,
  pctOfSen,
  roundPct,
} from '../format.rules';
import {
  factsChanged,
  insightCustomId,
  parseInsightCustomId,
  templateSummary,
  toAiFacts,
} from '../summary.rules';
import type { Fact } from '../facts.rules';

describe('format.rules (TR-AI-13: one formatter)', () => {
  it('money, percent, counts and month labels', () => {
    expect(formatMoneySen(123450n)).toBe('RM 1,234.50');
    expect(formatMoneySen(5n)).toBe('RM 0.05');
    expect(formatMoneySen(123456789012n)).toBe('RM 1,234,567,890.12');
    expect(formatMoneySen(-20000n)).toBe('-RM 200.00');
    expect(formatMoney('1234.5')).toBe('RM 1,234.50');
    expect(formatPct(24)).toBe('24%');
    expect(formatCount(1234)).toBe('1,234');
    expect(formatCount(-5)).toBe('-5');
    expect(monthLabel('2026-11')).toBe('November 2026');
    expect(monthLabel('2027-01')).toBe('January 2027');
    expect(() => monthLabel('2026-13')).toThrow();
  });

  it('exact rounding: half away from zero; targets and averages half up to the sen', () => {
    expect(roundPct(1n, 8n)).toBe(13); // 12.5
    expect(roundPct(1n, 3n)).toBe(33);
    expect(roundPct(-1n, 8n)).toBe(-13);
    expect(roundPct(0n, 5n)).toBe(0);
    expect(() => roundPct(1n, 0n)).toThrow();
    expect(pctOfSen(500000n, 50)).toBe(250000n);
    expect(pctOfSen(333n, 50)).toBe(167n);
    expect(averageSen(1000n, 3)).toBe(333n);
    expect(averageSen(1001n, 2)).toBe(501n);
  });
});

describe('summary.rules', () => {
  const facts: Fact[] = [
    { id: 'F09', priority: 11, text: '2 payments have no category yet', display: ['2'], names: [] },
    { id: 'F02', priority: 3, text: 'savings rate was 24%', display: ['24%'], names: [] },
    { id: 'F01', priority: 1, text: 'Needs: RM 1.00', display: ['RM 1.00'], names: [] },
    { id: 'F03', priority: 2, text: 'Food is up', display: [], names: [] },
  ];

  it('BR-INS-04: template from the top 3 facts by priority', () => {
    expect(templateSummary(facts)).toBe('Needs: RM 1.00. Food is up. Savings rate was 24%.');
  });

  it('TR-AI-10: custom ids round-trip', () => {
    const id = insightCustomId('0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b', '2026-11');
    expect(id).toBe('insight_0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b_202611');
    // The Batch API rejects any custom_id outside this pattern with a 400.
    expect(id).toMatch(/^[a-zA-Z0-9_-]{1,64}$/);
    expect(parseInsightCustomId(id)).toEqual({
      userId: '0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b',
      month: '2026-11',
    });
    expect(parseInsightCustomId('insight_x_202611')).toBeNull();
    expect(parseInsightCustomId('insight_0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b_202613')).toBeNull();
    expect(parseInsightCustomId('insight:0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b:2026-11')).toBeNull();
  });

  it('BR-INS-06: facts changed when any visible part differs, order ignored', () => {
    expect(factsChanged(facts, [...facts].reverse())).toBe(false);
    expect(factsChanged(facts, facts.slice(1))).toBe(true);
    expect(factsChanged(facts, [{ ...facts[0], display: ['3'] }, ...facts.slice(1)])).toBe(true);
    // names are internal and do not count.
    expect(
      factsChanged(
        facts,
        facts.map((f) => ({ ...f, names: ['x'] })),
      ),
    ).toBe(false);
  });

  it('TR-AI-13: AI facts carry only id, priority, text and display', () => {
    expect(toAiFacts(facts.slice(0, 1))).toEqual([
      { id: 'F09', priority: 11, text: '2 payments have no category yet', display: ['2'] },
    ]);
  });
});
