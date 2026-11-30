import { readdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { randomUUID } from 'node:crypto';
import { parse as parseYaml } from 'yaml';
import { z } from 'zod';
import { APP_KEYS, type AppKey } from './apps.js';
import { render, TemplateError } from './templates.js';

/** Parses offsets like "0s", "2s", "1.5s", "500ms", "2m" into milliseconds. */
export function parseDuration(value: string | number): number {
  if (typeof value === 'number') {
    if (!Number.isFinite(value) || value < 0) throw new Error(`invalid offset ${value}`);
    return value * 1000; // bare numbers are seconds
  }
  const m = /^\s*(\d+(?:\.\d+)?)\s*(ms|s|m|h)?\s*$/.exec(value);
  if (!m) throw new Error(`invalid offset "${value}" (use 0s, 2s, 500ms, 1m)`);
  const n = Number(m[1]);
  const unit = m[2] ?? 's';
  const factor = unit === 'ms' ? 1 : unit === 's' ? 1000 : unit === 'm' ? 60_000 : 3_600_000;
  return Math.round(n * factor);
}

const stepSchema = z.object({
  at: z.union([z.string(), z.number()]),
  app: z.enum(APP_KEYS as [AppKey, ...AppKey[]]),
  template: z.string().min(1),
  vars: z.record(z.string(), z.unknown()).nullish(),
  groupSummary: z.boolean().optional(),
  repeat: z.number().int().min(1).max(5).optional(),
  note: z.string().optional(),
});

const scenarioSchema = z.object({
  name: z.string().min(1),
  description: z.string().optional(),
  persona: z.string().optional(),
  steps: z.array(stepSchema).min(1),
});

export interface ScenarioStep {
  atMs: number;
  app: AppKey;
  template: string;
  vars: Record<string, unknown>;
  groupSummary?: boolean;
  repeat?: number;
  /** Rendered once at load time so a broken scenario fails before it runs. */
  title: string;
  text: string;
}

export interface Scenario {
  name: string;
  description?: string;
  persona?: string;
  steps: ScenarioStep[];
  durationMs: number;
}

export class ScenarioError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'ScenarioError';
  }
}

/** Parse and validate scenario YAML; every step's template is rendered to check its vars. */
export function parseScenario(source: string, fallbackName?: string): Scenario {
  let raw: unknown;
  try {
    raw = parseYaml(source);
  } catch (e) {
    throw new ScenarioError(`invalid YAML: ${(e as Error).message}`);
  }
  if (raw && typeof raw === 'object' && !('name' in raw) && fallbackName) {
    (raw as Record<string, unknown>)['name'] = fallbackName;
  }
  const parsed = scenarioSchema.safeParse(raw);
  if (!parsed.success) {
    const issue = parsed.error.issues[0];
    throw new ScenarioError(`invalid scenario: ${issue?.path.join('.') ?? ''} ${issue?.message ?? ''}`.trim());
  }
  const steps: ScenarioStep[] = parsed.data.steps.map((s, i) => {
    let atMs: number;
    try {
      atMs = parseDuration(s.at);
    } catch (e) {
      throw new ScenarioError(`step ${i}: ${(e as Error).message}`);
    }
    const vars = s.vars ?? {};
    let rendered;
    try {
      rendered = render(s.template, vars, s.app);
    } catch (e) {
      if (e instanceof TemplateError) throw new ScenarioError(`step ${i}: ${e.message}`);
      throw e;
    }
    const step: ScenarioStep = { atMs, app: s.app, template: s.template, vars, title: rendered.title, text: rendered.text };
    if (s.groupSummary !== undefined) step.groupSummary = s.groupSummary;
    if (s.repeat !== undefined) step.repeat = s.repeat;
    return step;
  });
  // Stable sort keeps file order for steps with the same offset.
  steps.sort((a, b) => a.atMs - b.atMs);
  const scenario: Scenario = {
    name: parsed.data.name,
    steps,
    durationMs: steps.reduce((max, s) => Math.max(max, s.atMs), 0),
  };
  if (parsed.data.description !== undefined) scenario.description = parsed.data.description;
  if (parsed.data.persona !== undefined) scenario.persona = parsed.data.persona;
  return scenario;
}

const NAME_RE = /^[a-z0-9][a-z0-9_-]*$/i;

export class ScenarioLibrary {
  constructor(readonly dir: string) {}

  async names(): Promise<string[]> {
    const files = await readdir(this.dir).catch(() => [] as string[]);
    return files
      .filter((f) => f.endsWith('.yaml') || f.endsWith('.yml'))
      .map((f) => f.replace(/\.ya?ml$/, ''))
      .sort();
  }

  /** Returns undefined when no file has that name. Throws ScenarioError when the file is invalid. */
  async load(name: string): Promise<Scenario | undefined> {
    if (!NAME_RE.test(name)) return undefined;
    for (const ext of ['.yaml', '.yml']) {
      const source = await readFile(join(this.dir, name + ext), 'utf8').catch(() => undefined);
      if (source !== undefined) return parseScenario(source, name);
    }
    return undefined;
  }
}

export interface StepEvent {
  step: ScenarioStep;
  index: number;
}

export interface RunStatus {
  runId: string;
  scenario: string;
  speed: number;
  startedAt: string;
  steps: number;
  posted: number;
  itemIds: string[];
  state: 'running' | 'done' | 'cancelled';
  durationMs: number;
}

/**
 * Plays a scenario: each step fires at atMs / speed after the start. `emit` posts the step
 * (enqueue to the outbox) and returns the created item id.
 */
export class ScenarioRunner {
  private readonly runs = new Map<string, { status: RunStatus; timers: NodeJS.Timeout[] }>();

  constructor(private readonly emit: (event: StepEvent) => string) {}

  run(scenario: Scenario, speed = 1): RunStatus {
    if (!Number.isFinite(speed) || speed <= 0) throw new ScenarioError('speed must be a positive number');
    const status: RunStatus = {
      runId: randomUUID(),
      scenario: scenario.name,
      speed,
      startedAt: new Date().toISOString(),
      steps: scenario.steps.length,
      posted: 0,
      itemIds: [],
      state: 'running',
      durationMs: Math.round(scenario.durationMs / speed),
    };
    const timers: NodeJS.Timeout[] = [];
    this.runs.set(status.runId, { status, timers });
    // Steps sharing an offset fire in file order: one timer per distinct offset.
    const groups = new Map<number, StepEvent[]>();
    scenario.steps.forEach((step, index) => {
      const delay = Math.round(step.atMs / speed);
      const list = groups.get(delay) ?? [];
      list.push({ step, index });
      groups.set(delay, list);
    });
    for (const [delay, events] of groups) {
      const fire = (): void => {
        if (status.state !== 'running') return;
        for (const ev of events) {
          status.itemIds.push(this.emit(ev));
          status.posted += 1;
        }
        if (status.posted >= status.steps) status.state = 'done';
      };
      timers.push(setTimeout(fire, delay));
    }
    return status;
  }

  get(runId: string): RunStatus | undefined {
    return this.runs.get(runId)?.status;
  }

  list(): RunStatus[] {
    return [...this.runs.values()].map((r) => r.status);
  }

  cancel(runId: string): boolean {
    const run = this.runs.get(runId);
    if (!run) return false;
    for (const t of run.timers) clearTimeout(t);
    if (run.status.state === 'running') run.status.state = 'cancelled';
    return true;
  }

  cancelAll(): void {
    for (const id of this.runs.keys()) this.cancel(id);
  }
}
