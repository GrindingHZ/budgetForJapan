import Fastify, { LogController, type FastifyInstance, type FastifyReply, type FastifyServerOptions } from 'fastify';
import { z } from 'zod';
import { APP_KEYS, packageFor, type AppKey } from './apps.js';
import { Outbox, type OutboxItem } from './outbox.js';
import { ScenarioError, ScenarioLibrary, ScenarioRunner } from './scenarios.js';
import { render, requiredVars, TEMPLATES, TemplateError } from './templates.js';

export interface AppOptions {
  outbox?: Outbox;
  scenariosDir: string;
  /** Upper bound for ?wait= in seconds. */
  maxWaitS?: number;
  logger?: FastifyServerOptions['logger'];
}

export interface SimApp {
  app: FastifyInstance;
  outbox: Outbox;
  runner: ScenarioRunner;
  library: ScenarioLibrary;
}

const notificationSchema = z.object({
  app: z.enum(APP_KEYS as [AppKey, ...AppKey[]]),
  template: z.string().min(1),
  vars: z.record(z.string(), z.unknown()).nullish(),
  groupSummary: z.boolean().optional(),
  repeat: z.number().int().min(1).max(5).optional(),
});

const runSchema = z
  .object({ speed: z.number().positive().max(1000).optional() })
  .nullish();

const PACKAGE_RE = /^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z0-9_]+)+$/;

function sendError(reply: FastifyReply, status: number, code: string, message: string): FastifyReply {
  return reply.code(status).send({ error: { code, message } });
}

function publicItem(item: OutboxItem): Record<string, unknown> {
  return {
    id: item.id,
    package: item.package,
    app: item.app,
    template: item.template,
    source: item.source,
    title: item.title,
    text: item.text,
    groupSummary: item.groupSummary,
    repeat: item.repeat,
    state: item.state,
    deliveries: item.deliveries,
    createdAt: item.createdAt,
    ackedAt: item.ackedAt,
    leaseUntil: item.leaseUntil !== undefined ? new Date(item.leaseUntil).toISOString() : undefined,
  };
}

export function buildApp(options: AppOptions): SimApp {
  const outbox = options.outbox ?? new Outbox();
  const library = new ScenarioLibrary(options.scenariosDir);
  const maxWaitS = options.maxWaitS ?? 60;
  const app = Fastify({
    logger: options.logger ?? false,
    // Long-polls and health checks would flood the log; the outbox logs deliveries itself.
    logController: new LogController({
      disableRequestLogging: (request) => request.url === '/health' || request.url.startsWith('/v1/outbox/'),
    }),
  });

  const runner = new ScenarioRunner(({ step }) => {
    const item = outbox.enqueue({
      package: packageFor(step.app),
      app: step.app,
      template: step.template,
      title: step.title,
      text: step.text,
      ...(step.groupSummary !== undefined ? { groupSummary: step.groupSummary } : {}),
      ...(step.repeat !== undefined ? { repeat: step.repeat } : {}),
      source: 'scenario',
    });
    app.log.info({ id: item.id, package: item.package, template: item.template }, 'scenario step enqueued');
    return item.id;
  });

  app.addHook('onClose', async () => {
    runner.cancelAll();
    outbox.close();
  });

  app.get('/health', async () => ({ status: 'ok', service: 'sim-worker' }));

  // TR-SIM-04: Appendix C templates.
  app.get('/v1/templates', async () =>
    TEMPLATES.map((t) => ({
      id: t.id,
      app: t.app,
      package: packageFor(t.app),
      title: t.title,
      text: t.text,
      expected: t.expected,
      vars: requiredVars(t),
      assumed: t.assumed === true,
    })),
  );

  // TR-SIM-04: render a template and enqueue it to the app's outbox.
  app.post('/v1/notifications', async (request, reply) => {
    const parsed = notificationSchema.safeParse(request.body);
    if (!parsed.success) {
      const issue = parsed.error.issues[0];
      return sendError(reply, 400, 'VALIDATION', `${issue?.path.join('.') ?? ''}: ${issue?.message ?? 'invalid body'}`);
    }
    const body = parsed.data;
    let rendered;
    try {
      rendered = render(body.template, body.vars ?? {}, body.app);
    } catch (e) {
      if (e instanceof TemplateError) {
        return sendError(reply, e.code === 'UNKNOWN_TEMPLATE' ? 404 : 400, e.code, e.message);
      }
      throw e;
    }
    const item = outbox.enqueue({
      package: packageFor(body.app),
      app: body.app,
      template: rendered.template,
      title: rendered.title,
      text: rendered.text,
      ...(body.groupSummary !== undefined ? { groupSummary: body.groupSummary } : {}),
      ...(body.repeat !== undefined ? { repeat: body.repeat } : {}),
      source: 'api',
    });
    app.log.info({ id: item.id, package: item.package, template: item.template }, 'notification enqueued');
    return reply.code(201).send(publicItem(item));
  });

  app.get('/v1/scenarios', async () => {
    const names = await library.names();
    return Promise.all(
      names.map(async (name) => {
        try {
          const s = await library.load(name);
          return {
            name,
            description: s?.description,
            persona: s?.persona,
            steps: s?.steps.length ?? 0,
            durationMs: s?.durationMs ?? 0,
          };
        } catch (e) {
          return { name, error: (e as Error).message };
        }
      }),
    );
  });

  app.get<{ Params: { name: string } }>('/v1/scenarios/:name', async (request, reply) => {
    try {
      const s = await library.load(request.params.name);
      if (!s) return sendError(reply, 404, 'NOT_FOUND', `no scenario "${request.params.name}"`);
      return s;
    } catch (e) {
      if (e instanceof ScenarioError) return sendError(reply, 422, 'INVALID_SCENARIO', e.message);
      throw e;
    }
  });

  // TR-SIM-04: play a scenario; steps fire at their `at` offset divided by speed.
  app.post<{ Params: { name: string } }>('/v1/scenarios/:name/run', async (request, reply) => {
    const parsed = runSchema.safeParse(request.body);
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION', 'speed must be a positive number');
    try {
      const s = await library.load(request.params.name);
      if (!s) return sendError(reply, 404, 'NOT_FOUND', `no scenario "${request.params.name}"`);
      const status = runner.run(s, parsed.data?.speed ?? 1);
      app.log.info({ runId: status.runId, scenario: s.name, speed: status.speed }, 'scenario started');
      return reply.code(202).send(status);
    } catch (e) {
      if (e instanceof ScenarioError) return sendError(reply, 422, 'INVALID_SCENARIO', e.message);
      throw e;
    }
  });

  app.get('/v1/runs', async () => runner.list());

  app.get<{ Params: { id: string } }>('/v1/runs/:id', async (request, reply) => {
    const status = runner.get(request.params.id);
    if (!status) return sendError(reply, 404, 'NOT_FOUND', 'unknown run');
    return status;
  });

  app.delete<{ Params: { id: string } }>('/v1/runs/:id', async (request, reply) => {
    if (!runner.cancel(request.params.id)) return sendError(reply, 404, 'NOT_FOUND', 'unknown run');
    return runner.get(request.params.id);
  });

  // Debug view of every item and its delivery state.
  app.get<{ Querystring: { package?: string } }>('/v1/outbox', async (request) => ({
    leaseMs: outbox.leaseMs,
    items: outbox.list(request.query.package).map(publicItem),
  }));

  app.delete('/v1/outbox', async (_request, reply) => {
    outbox.clear();
    return reply.code(204).send();
  });

  // TR-SIM-02: Fake Bank long-poll. Resolves early when an item arrives, [] at timeout.
  app.get<{ Params: { package: string }; Querystring: { wait?: string } }>(
    '/v1/outbox/:package',
    async (request, reply) => {
      const pkg = request.params.package;
      if (!PACKAGE_RE.test(pkg)) return sendError(reply, 400, 'VALIDATION', 'invalid package name');
      const waitRaw = request.query.wait;
      const wait = waitRaw === undefined || waitRaw === '' ? 25 : Number(waitRaw);
      if (!Number.isFinite(wait) || wait < 0) return sendError(reply, 400, 'VALIDATION', 'wait must be seconds >= 0');
      const waitMs = Math.min(wait, maxWaitS) * 1000;
      const controller = new AbortController();
      const onClose = (): void => {
        if (!reply.raw.writableEnded) controller.abort();
      };
      reply.raw.once('close', onClose);
      const items = await outbox.poll(pkg, waitMs, controller.signal);
      reply.raw.off('close', onClose);
      if (items.length > 0) {
        app.log.info({ package: pkg, ids: items.map((i) => i.id) }, 'outbox delivered');
      }
      return reply.header('cache-control', 'no-store').send(items);
    },
  );

  app.post<{ Params: { id: string } }>('/v1/outbox/:id/ack', async (request, reply) => {
    if (!outbox.ack(request.params.id)) return sendError(reply, 404, 'NOT_FOUND', 'unknown outbox item');
    const item = outbox.get(request.params.id);
    return { id: request.params.id, state: item?.state ?? 'acked' };
  });

  return { app, outbox, runner, library };
}
