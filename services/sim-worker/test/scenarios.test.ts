import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { PACKAGE_ROOT } from '../src/config.js';
import { parseDuration, parseScenario, ScenarioError, ScenarioLibrary, ScenarioRunner, type StepEvent } from '../src/scenarios.js';
import { TEMPLATES } from '../src/templates.js';

const DIR = join(PACKAGE_ROOT, 'scenarios');
const library = new ScenarioLibrary(DIR);

describe('parseDuration', () => {
  it.each([
    ['0s', 0],
    ['2s', 2000],
    ['1.5s', 1500],
    ['500ms', 500],
    ['2m', 120_000],
    ['1h', 3_600_000],
    ['3', 3000],
  ])('%s -> %d ms', (input, ms) => expect(parseDuration(input)).toBe(ms));

  it('accepts bare numbers as seconds and rejects junk', () => {
    expect(parseDuration(4)).toBe(4000);
    expect(() => parseDuration('soon')).toThrow();
    expect(() => parseDuration('-1s')).toThrow();
    expect(() => parseDuration(-1)).toThrow();
  });
});

describe('scenario files (TR-SIM-04)', () => {
  it('lists the bundled scenarios', async () => {
    expect(await library.names()).toEqual(['all-templates', 'cold-start', 'duplicates', 'morning', 'person-transfer', 'reload']);
  });

  it('every bundled scenario parses', async () => {
    for (const name of await library.names()) {
      const s = await library.load(name);
      expect(s?.name).toBe(name);
      expect(s?.steps.length).toBeGreaterThan(0);
    }
  });

  it('morning.yaml matches spec 15.3', async () => {
    const s = (await library.load('morning'))!;
    expect(s.steps.map((x) => [x.atMs, x.app, x.template])).toEqual([
      [0, 'maybank', 'maybank_spent_at'],
      [2000, 'tng', 'tng_paid_to'],
      [4000, 'tng', 'tng_reload'],
      [6000, 'maybank', 'maybank_transferred'],
      [6000, 'tng', 'tng_transfer_success'],
      [8000, 'tng', 'tng_promo_gold'],
    ]);
    expect(s.steps[0]?.text).toBe('You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details');
    expect(s.durationMs).toBe(8000);
  });

  it('duplicates.yaml has the cross-app RM 30.00 pair within 5 min, a repeat:2 and a group summary', async () => {
    const s = (await library.load('duplicates'))!;
    const thirty = s.steps.filter((x) => x.text.includes('RM 30.00') || x.text.includes('RM30.00'));
    expect(new Set(thirty.map((x) => x.app))).toEqual(new Set(['maybank', 'tng']));
    expect(s.durationMs).toBeLessThan(5 * 60_000);
    expect(s.steps.some((x) => x.repeat === 2)).toBe(true);
    expect(s.steps.some((x) => x.groupSummary === true)).toBe(true);
  });

  it('E2E scenarios carry the spec texts', async () => {
    const texts = async (n: string): Promise<string[]> => (await library.load(n))!.steps.map((x) => x.text);
    expect(await texts('cold-start')).toEqual([
      'You have paid RM6.90 to ZUS COFFEE.',
      'M2U: You have successfully paid RM8.00 to KEDAI RUNCIT AH SENG.',
    ]);
    expect(await texts('person-transfer')).toEqual(["You've transferred RM 300.00 to HAFIZ BIN RAHMAN"]);
    expect(await texts('reload')).toEqual(["RM50.00 has been reloaded to your Touch 'n Go eWallet balance."]);
  });

  it('all-templates.yaml uses every template exactly once', async () => {
    const s = (await library.load('all-templates'))!;
    expect(s.steps.map((x) => x.template).sort()).toEqual(TEMPLATES.map((t) => t.id).sort());
  });

  it('unknown names and path tricks return undefined', async () => {
    expect(await library.load('nope')).toBeUndefined();
    expect(await library.load('../package')).toBeUndefined();
  });

  it('rejects invalid scenarios with a clear error', () => {
    expect(() => parseScenario('name: x\nsteps: []')).toThrow(ScenarioError);
    expect(() => parseScenario('name: x\nsteps:\n  - { at: 0s, app: bank, template: tng_reload, vars: { amount: "1.00" } }')).toThrow(/app/);
    expect(() => parseScenario('name: x\nsteps:\n  - { at: 0s, app: maybank, template: tng_reload, vars: { amount: "1.00" } }')).toThrow(/belongs to app/);
    expect(() => parseScenario('name: x\nsteps:\n  - { at: 0s, app: tng, template: tng_reload, vars: { amount: 1.5 } }')).toThrow(/string/);
    expect(() => parseScenario('name: x\nsteps:\n  - { at: later, app: tng, template: tng_reload, vars: { amount: "1.00" } }')).toThrow(/offset/);
    expect(() => parseScenario('{ not yaml')).toThrow(ScenarioError);
  });

  it('sorts steps by offset, keeping file order for ties', () => {
    const s = parseScenario(
      [
        'name: order',
        'steps:',
        '  - { at: 2s, app: tng, template: tng_reload, vars: { amount: "3.00" } }',
        '  - { at: 0s, app: tng, template: tng_reload, vars: { amount: "1.00" } }',
        '  - { at: 2s, app: tng, template: tng_reload, vars: { amount: "4.00" } }',
      ].join('\n'),
    );
    expect(s.steps.map((x) => x.vars['amount'])).toEqual(['1.00', '3.00', '4.00']);
  });

  it('the raw file of morning.yaml contains the spec lines', () => {
    const raw = readFileSync(join(DIR, 'morning.yaml'), 'utf8');
    expect(raw).toContain('template: tng_promo_gold');
  });
});

describe('ScenarioRunner timing (fake timers)', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('fires steps at their offsets', async () => {
    const s = (await library.load('morning'))!;
    const fired: StepEvent[] = [];
    const runner = new ScenarioRunner((e) => {
      fired.push(e);
      return `item-${e.index}`;
    });
    const status = runner.run(s);
    expect(status).toMatchObject({ scenario: 'morning', steps: 6, posted: 0, state: 'running', durationMs: 8000 });
    await vi.advanceTimersByTimeAsync(0);
    expect(fired.map((e) => e.step.template)).toEqual(['maybank_spent_at']);
    await vi.advanceTimersByTimeAsync(1999);
    expect(fired).toHaveLength(1);
    await vi.advanceTimersByTimeAsync(1);
    expect(fired).toHaveLength(2);
    await vi.advanceTimersByTimeAsync(4000);
    // Both 6s steps fire together, Maybank first (file order).
    expect(fired.map((e) => e.step.app).slice(3)).toEqual(['maybank', 'tng']);
    await vi.advanceTimersByTimeAsync(2000);
    expect(runner.get(status.runId)).toMatchObject({ posted: 6, state: 'done' });
    expect(runner.get(status.runId)?.itemIds).toEqual(['item-0', 'item-1', 'item-2', 'item-3', 'item-4', 'item-5']);
  });

  it('speed scales the offsets', async () => {
    const s = (await library.load('morning'))!;
    const times: number[] = [];
    const start = Date.now();
    const runner = new ScenarioRunner(() => {
      times.push(Date.now() - start);
      return 'x';
    });
    expect(runner.run(s, 2).durationMs).toBe(4000);
    await vi.advanceTimersByTimeAsync(4000);
    expect(times).toEqual([0, 1000, 2000, 3000, 3000, 4000]);
  });

  it('cancel stops the remaining steps', async () => {
    const s = (await library.load('morning'))!;
    let count = 0;
    const runner = new ScenarioRunner(() => String(++count));
    const status = runner.run(s);
    await vi.advanceTimersByTimeAsync(2000);
    expect(runner.cancel(status.runId)).toBe(true);
    await vi.advanceTimersByTimeAsync(10_000);
    expect(count).toBe(2);
    expect(runner.get(status.runId)?.state).toBe('cancelled');
    expect(runner.cancel('nope')).toBe(false);
  });

  it('rejects a non-positive speed', async () => {
    const s = (await library.load('reload'))!;
    const runner = new ScenarioRunner(() => 'x');
    expect(() => runner.run(s, 0)).toThrow(ScenarioError);
    expect(() => runner.run(s, -1)).toThrow(ScenarioError);
  });
});
