import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { Outbox } from '../src/outbox.js';

const PKG = 'com.maybank2u.life';
let seq = 0;
const ids = (): string => `id-${++seq}`;

describe('Outbox long-poll, ack and redelivery (TR-SIM-02)', () => {
  let outbox: Outbox;
  beforeEach(() => {
    vi.useFakeTimers();
    seq = 0;
    outbox = new Outbox({ leaseMs: 30_000, idFactory: ids });
  });
  afterEach(() => {
    outbox.close();
    vi.useRealTimers();
  });

  it('returns queued items at once and only for that package', async () => {
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a' });
    outbox.enqueue({ package: 'my.com.tngdigital.ewallet', title: 'TnG', text: 'b' });
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'c', repeat: 2, groupSummary: true });
    const items = await outbox.poll(PKG, 25_000);
    expect(items).toEqual([
      { id: 'id-1', title: 'Maybank', text: 'a' },
      { id: 'id-3', title: 'Maybank', text: 'c', repeat: 2, groupSummary: true },
    ]);
  });

  it('resolves early when an item arrives during the wait', async () => {
    const pending = outbox.poll(PKG, 25_000);
    expect(outbox.waitingPollers(PKG)).toBe(1);
    await vi.advanceTimersByTimeAsync(5_000);
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'x' });
    await expect(pending).resolves.toEqual([{ id: 'id-1', title: 'Maybank', text: 'x' }]);
    expect(outbox.waitingPollers(PKG)).toBe(0);
  });

  it('does not wake a poller of another package', async () => {
    const pending = outbox.poll(PKG, 25_000);
    let settled = false;
    void pending.then(() => (settled = true));
    outbox.enqueue({ package: 'com.grabtaxi.passenger', title: 'Grab', text: 'x' });
    await vi.advanceTimersByTimeAsync(1_000);
    expect(settled).toBe(false);
    await vi.advanceTimersByTimeAsync(24_000);
    await expect(pending).resolves.toEqual([]);
  });

  it('resolves with [] at the timeout', async () => {
    const pending = outbox.poll(PKG, 25_000);
    await vi.advanceTimersByTimeAsync(24_999);
    expect(outbox.waitingPollers(PKG)).toBe(1);
    await vi.advanceTimersByTimeAsync(1);
    await expect(pending).resolves.toEqual([]);
    expect(outbox.waitingPollers(PKG)).toBe(0);
  });

  it('wait 0 returns at once', async () => {
    await expect(outbox.poll(PKG, 0)).resolves.toEqual([]);
  });

  it('abort signal releases the waiter with []', async () => {
    const ac = new AbortController();
    const pending = outbox.poll(PKG, 25_000, ac.signal);
    ac.abort();
    await expect(pending).resolves.toEqual([]);
    expect(outbox.waitingPollers(PKG)).toBe(0);
    // Item enqueued afterwards stays queued for the next poll.
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'later' });
    expect(outbox.get('id-1')?.state).toBe('queued');
  });

  it('a leased item is not handed out twice before its lease expires', async () => {
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a' });
    expect(await outbox.poll(PKG, 0)).toHaveLength(1);
    expect(outbox.get('id-1')?.state).toBe('leased');
    expect(await outbox.poll(PKG, 0)).toEqual([]);
  });

  it('acked items are never redelivered', async () => {
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a' });
    await outbox.poll(PKG, 0);
    expect(outbox.ack('id-1')).toBe(true);
    expect(outbox.ack('id-1')).toBe(true); // idempotent
    expect(outbox.get('id-1')?.state).toBe('acked');
    await vi.advanceTimersByTimeAsync(60_000);
    expect(await outbox.poll(PKG, 0)).toEqual([]);
    expect(outbox.ack('missing')).toBe(false);
  });

  it('unacked items are redelivered after the lease timeout', async () => {
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a' });
    await outbox.poll(PKG, 0);
    await vi.advanceTimersByTimeAsync(29_000);
    expect(await outbox.poll(PKG, 0)).toEqual([]);
    await vi.advanceTimersByTimeAsync(1_000);
    expect(await outbox.poll(PKG, 0)).toEqual([{ id: 'id-1', title: 'Maybank', text: 'a' }]);
    expect(outbox.get('id-1')?.deliveries).toBe(2);
  });

  it('a waiting poller is woken when a lease expires', async () => {
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a' });
    await outbox.poll(PKG, 0); // leased, never acked (Fake Bank crashed)
    const pending = outbox.poll(PKG, 60_000);
    await vi.advanceTimersByTimeAsync(30_001);
    await expect(pending).resolves.toEqual([{ id: 'id-1', title: 'Maybank', text: 'a' }]);
  });

  it('two waiters: the first gets the item, the second keeps waiting', async () => {
    const first = outbox.poll(PKG, 25_000);
    const second = outbox.poll(PKG, 25_000);
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a' });
    await expect(first).resolves.toHaveLength(1);
    expect(outbox.waitingPollers(PKG)).toBe(1);
    await vi.advanceTimersByTimeAsync(25_000);
    await expect(second).resolves.toEqual([]);
  });

  it('repeat 1 is not sent on the wire', async () => {
    outbox.enqueue({ package: PKG, title: 'Maybank', text: 'a', repeat: 1, groupSummary: false });
    expect(await outbox.poll(PKG, 0)).toEqual([{ id: 'id-1', title: 'Maybank', text: 'a' }]);
  });
});
