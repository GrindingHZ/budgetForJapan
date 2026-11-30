import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { PACKAGE_ROOT } from '../src/config.js';
import { Outbox } from '../src/outbox.js';
import { buildApp, type SimApp } from '../src/server.js';

const MAYBANK = 'com.maybank2u.life';
const TNG = 'my.com.tngdigital.ewallet';

describe('sim-worker HTTP API', () => {
  let sim: SimApp;
  beforeEach(async () => {
    sim = buildApp({ outbox: new Outbox({ leaseMs: 200 }), scenariosDir: join(PACKAGE_ROOT, 'scenarios') });
    await sim.app.ready();
  });
  afterEach(async () => {
    vi.useRealTimers();
    await sim.app.close();
  });

  it('GET /health', async () => {
    const res = await sim.app.inject({ method: 'GET', url: '/health' });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ status: 'ok', service: 'sim-worker' });
  });

  it('TR-SIM-04 GET /v1/templates lists every Appendix C template', async () => {
    const res = await sim.app.inject({ method: 'GET', url: '/v1/templates' });
    const list = res.json() as { id: string; app: string; package: string; title: string; text: string; expected: string }[];
    expect(list).toHaveLength(18);
    expect(list.find((t) => t.id === 'gwallet_tap')).toMatchObject({
      app: 'gwallet',
      package: 'com.google.android.apps.walletnfcrel',
      title: '{merchant}',
      text: 'RM{amount} with Visa ••{last4}',
      expected: 'Spent, shop from title',
    });
  });

  it('TR-SIM-04 POST /v1/notifications renders and enqueues to the app outbox', async () => {
    const res = await sim.app.inject({
      method: 'POST',
      url: '/v1/notifications',
      payload: { app: 'maybank', template: 'maybank_spent_at', vars: { amount: '12.50', merchant: 'JAYA GROCER - PUBLIKA' }, repeat: 2, groupSummary: true },
    });
    expect(res.statusCode).toBe(201);
    const item = res.json() as { id: string; package: string; title: string; text: string; state: string };
    expect(item).toMatchObject({
      package: MAYBANK,
      title: 'Maybank',
      text: 'You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details',
      state: 'queued',
      repeat: 2,
      groupSummary: true,
    });
    const poll = await sim.app.inject({ method: 'GET', url: `/v1/outbox/${MAYBANK}?wait=0` });
    expect(poll.json()).toEqual([
      { id: item.id, title: 'Maybank', text: 'You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details', groupSummary: true, repeat: 2 },
    ]);
  });

  it('POST /v1/notifications validation errors', async () => {
    const post = (payload: object) => sim.app.inject({ method: 'POST', url: '/v1/notifications', payload });
    expect((await post({ app: 'bank', template: 'tng_reload', vars: { amount: '1.00' } })).statusCode).toBe(400);
    expect((await post({ app: 'tng', template: 'nope' })).statusCode).toBe(404);
    const wrongApp = await post({ app: 'maybank', template: 'tng_reload', vars: { amount: '1.00' } });
    expect(wrongApp.statusCode).toBe(400);
    expect(wrongApp.json()).toMatchObject({ error: { code: 'WRONG_APP' } });
    expect((await post({ app: 'tng', template: 'tng_reload' })).json()).toMatchObject({ error: { code: 'MISSING_VAR' } });
    expect((await post({ app: 'tng', template: 'tng_reload', vars: { amount: 1.5 } })).json()).toMatchObject({ error: { code: 'INVALID_VAR' } });
    expect((await post({ app: 'tng', template: 'tng_reload', vars: { amount: '1.00' }, repeat: 9 })).statusCode).toBe(400);
  });

  it('TR-SIM-02 Google Wallet items carry the merchant as the title', async () => {
    await sim.app.inject({ method: 'POST', url: '/v1/notifications', payload: { app: 'gwallet', template: 'gwallet_tap', vars: { amount: '12.50', merchant: 'Jaya Grocer', last4: '4321' } } });
    const poll = await sim.app.inject({ method: 'GET', url: '/v1/outbox/com.google.android.apps.walletnfcrel?wait=0' });
    expect(poll.json()).toMatchObject([{ title: 'Jaya Grocer', text: 'RM12.50 with Visa ••4321' }]);
  });

  it('long-poll resolves early when an item arrives', async () => {
    const started = Date.now();
    const pending = sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=5` });
    await new Promise((r) => setTimeout(r, 50));
    expect(sim.outbox.waitingPollers(TNG)).toBe(1);
    await sim.app.inject({ method: 'POST', url: '/v1/notifications', payload: { app: 'tng', template: 'tng_reload', vars: { amount: '50.00' } } });
    const res = await pending;
    expect(Date.now() - started).toBeLessThan(2000);
    expect(res.json()).toMatchObject([{ title: "Touch 'n Go eWallet", text: "RM50.00 has been reloaded to your Touch 'n Go eWallet balance." }]);
  });

  it('long-poll returns [] at timeout', async () => {
    const started = Date.now();
    const res = await sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=0.2` });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual([]);
    expect(Date.now() - started).toBeGreaterThanOrEqual(190);
  });

  it('long-poll rejects a bad package or wait', async () => {
    expect((await sim.app.inject({ method: 'GET', url: '/v1/outbox/nodots?wait=0' })).statusCode).toBe(400);
    expect((await sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=abc` })).statusCode).toBe(400);
  });

  it('ack stops redelivery; unacked items come back after the lease', async () => {
    const post = (amount: string) =>
      sim.app.inject({ method: 'POST', url: '/v1/notifications', payload: { app: 'tng', template: 'tng_reload', vars: { amount } } });
    const a = (await post('1.00')).json() as { id: string };
    const b = (await post('2.00')).json() as { id: string };
    const first = (await sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=0` })).json() as { id: string }[];
    expect(first.map((i) => i.id)).toEqual([a.id, b.id]);

    const ack = await sim.app.inject({ method: 'POST', url: `/v1/outbox/${a.id}/ack` });
    expect(ack.statusCode).toBe(200);
    expect(ack.json()).toEqual({ id: a.id, state: 'acked' });
    expect((await sim.app.inject({ method: 'POST', url: '/v1/outbox/nope/ack' })).statusCode).toBe(404);

    // Within the lease nothing is redelivered.
    expect((await sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=0` })).json()).toEqual([]);
    // A waiting poll is woken by the lease expiry (leaseMs 200) and gets only the unacked item.
    const again = (await sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=3` })).json() as { id: string }[];
    expect(again.map((i) => i.id)).toEqual([b.id]);

    const debug = (await sim.app.inject({ method: 'GET', url: '/v1/outbox' })).json() as { items: { id: string; state: string; deliveries: number }[] };
    expect(debug.items.find((i) => i.id === a.id)).toMatchObject({ state: 'acked', deliveries: 1 });
    expect(debug.items.find((i) => i.id === b.id)).toMatchObject({ state: 'leased', deliveries: 2 });

    expect((await sim.app.inject({ method: 'DELETE', url: '/v1/outbox' })).statusCode).toBe(204);
    expect(((await sim.app.inject({ method: 'GET', url: '/v1/outbox' })).json() as { items: unknown[] }).items).toEqual([]);
  });

  it('GET /v1/scenarios and /v1/scenarios/:name', async () => {
    const list = (await sim.app.inject({ method: 'GET', url: '/v1/scenarios' })).json() as { name: string; steps: number }[];
    expect(list.map((s) => s.name)).toEqual(['all-templates', 'cold-start', 'duplicates', 'morning', 'person-transfer', 'reload']);
    expect(list.find((s) => s.name === 'morning')?.steps).toBe(6);
    const one = await sim.app.inject({ method: 'GET', url: '/v1/scenarios/morning' });
    expect(one.json()).toMatchObject({ name: 'morning', durationMs: 8000 });
    expect((await sim.app.inject({ method: 'GET', url: '/v1/scenarios/nope' })).statusCode).toBe(404);
  });

  it('TR-SIM-04 POST /v1/scenarios/:name/run plays the steps into the outboxes (speed scales)', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'Date'] });
    const res = await sim.app.inject({ method: 'POST', url: '/v1/scenarios/morning/run', payload: { speed: 2 } });
    expect(res.statusCode).toBe(202);
    const run = res.json() as { runId: string; steps: number; durationMs: number; speed: number };
    expect(run).toMatchObject({ steps: 6, durationMs: 4000, speed: 2 });

    await vi.advanceTimersByTimeAsync(0);
    expect(sim.outbox.list(MAYBANK)).toHaveLength(1);
    expect(sim.outbox.list(TNG)).toHaveLength(0);
    await vi.advanceTimersByTimeAsync(1000);
    expect(sim.outbox.list(TNG).map((i) => i.text)).toEqual(['You have paid RM6.90 to ZUS COFFEE.']);
    await vi.advanceTimersByTimeAsync(3000);
    expect(sim.outbox.list(MAYBANK)).toHaveLength(2);
    expect(sim.outbox.list(TNG).map((i) => i.template)).toEqual(['tng_paid_to', 'tng_reload', 'tng_transfer_success', 'tng_promo_gold']);
    vi.useRealTimers();
    const status = (await sim.app.inject({ method: 'GET', url: `/v1/runs/${run.runId}` })).json();
    expect(status).toMatchObject({ state: 'done', posted: 6 });
  });

  it('scenario run errors', async () => {
    expect((await sim.app.inject({ method: 'POST', url: '/v1/scenarios/nope/run', payload: {} })).statusCode).toBe(404);
    expect((await sim.app.inject({ method: 'POST', url: '/v1/scenarios/morning/run', payload: { speed: 0 } })).statusCode).toBe(400);
    expect((await sim.app.inject({ method: 'POST', url: '/v1/scenarios/morning/run', payload: { speed: 'fast' } })).statusCode).toBe(400);
    // No body at all is fine (speed 1).
    const ok = await sim.app.inject({ method: 'POST', url: '/v1/scenarios/reload/run' });
    expect(ok.statusCode).toBe(202);
  });

  it('duplicates scenario delivers repeat and groupSummary flags', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'Date'] });
    await sim.app.inject({ method: 'POST', url: '/v1/scenarios/duplicates/run', payload: { speed: 100 } });
    await vi.advanceTimersByTimeAsync(100);
    vi.useRealTimers();
    const tng = (await sim.app.inject({ method: 'GET', url: `/v1/outbox/${TNG}?wait=0` })).json() as { repeat?: number }[];
    const mb = (await sim.app.inject({ method: 'GET', url: `/v1/outbox/${MAYBANK}?wait=0` })).json() as { groupSummary?: boolean }[];
    expect(tng.some((i) => i.repeat === 2)).toBe(true);
    expect(mb.some((i) => i.groupSummary === true)).toBe(true);
  });
});
