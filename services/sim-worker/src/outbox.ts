import { randomUUID } from 'node:crypto';

/** What Fake Bank receives on the long-poll (TR-SIM-02). */
export interface OutboxDelivery {
  id: string;
  title: string;
  text: string;
  groupSummary?: boolean;
  repeat?: number;
}

export type OutboxState = 'queued' | 'leased' | 'acked';

export interface OutboxItem extends OutboxDelivery {
  package: string;
  app?: string;
  template?: string;
  source?: string;
  state: OutboxState;
  createdAt: string;
  leaseUntil?: number;
  deliveries: number;
  ackedAt?: string;
}

export interface EnqueueInput {
  package: string;
  title: string;
  text: string;
  groupSummary?: boolean;
  repeat?: number;
  app?: string;
  template?: string;
  source?: string;
}

export interface OutboxOptions {
  /** Unacked items become deliverable again after this many ms. */
  leaseMs?: number;
  idFactory?: () => string;
}

interface Waiter {
  resolve: (items: OutboxDelivery[]) => void;
  timer: NodeJS.Timeout;
}

function toDelivery(item: OutboxItem): OutboxDelivery {
  const out: OutboxDelivery = { id: item.id, title: item.title, text: item.text };
  if (item.groupSummary) out.groupSummary = true;
  if (item.repeat !== undefined && item.repeat > 1) out.repeat = item.repeat;
  return out;
}

/**
 * In-memory outbox per package. A poll takes every deliverable item (queued, or leased with an
 * expired lease) and leases it; an ack removes it from delivery for good. Unacked items are
 * redelivered once their lease runs out, so a Fake Bank crash between notify and ack retries.
 */
export class Outbox {
  private readonly items = new Map<string, OutboxItem>();
  private readonly waiters = new Map<string, Set<Waiter>>();
  private readonly leaseTimers = new Set<NodeJS.Timeout>();
  readonly leaseMs: number;
  private readonly idFactory: () => string;

  constructor(options: OutboxOptions = {}) {
    this.leaseMs = options.leaseMs ?? 30_000;
    this.idFactory = options.idFactory ?? randomUUID;
  }

  enqueue(input: EnqueueInput): OutboxItem {
    const item: OutboxItem = {
      id: this.idFactory(),
      package: input.package,
      title: input.title,
      text: input.text,
      state: 'queued',
      createdAt: new Date().toISOString(),
      deliveries: 0,
    };
    if (input.groupSummary) item.groupSummary = true;
    if (input.repeat !== undefined && input.repeat > 1) item.repeat = input.repeat;
    if (input.app !== undefined) item.app = input.app;
    if (input.template !== undefined) item.template = input.template;
    if (input.source !== undefined) item.source = input.source;
    this.items.set(item.id, item);
    this.wake(item.package);
    return item;
  }

  /** Lease and return every item deliverable now for this package (may be empty). */
  take(pkg: string): OutboxDelivery[] {
    const now = Date.now();
    const taken: OutboxItem[] = [];
    for (const item of this.items.values()) {
      if (item.package !== pkg) continue;
      const deliverable =
        item.state === 'queued' || (item.state === 'leased' && (item.leaseUntil ?? 0) <= now);
      if (!deliverable) continue;
      item.state = 'leased';
      item.leaseUntil = now + this.leaseMs;
      item.deliveries += 1;
      taken.push(item);
    }
    if (taken.length > 0) this.scheduleLeaseExpiry(pkg);
    return taken.map(toDelivery);
  }

  /**
   * Long-poll: resolves at once when items are deliverable, otherwise when one arrives (or a
   * lease expires), or with [] after waitMs. `signal` cancels the wait (client went away).
   */
  poll(pkg: string, waitMs: number, signal?: AbortSignal): Promise<OutboxDelivery[]> {
    const now = this.take(pkg);
    if (now.length > 0 || waitMs <= 0) return Promise.resolve(now);
    return new Promise((resolve) => {
      const set = this.waiters.get(pkg) ?? new Set<Waiter>();
      this.waiters.set(pkg, set);
      const finish = (items: OutboxDelivery[]): void => {
        clearTimeout(waiter.timer);
        set.delete(waiter);
        if (set.size === 0) this.waiters.delete(pkg);
        signal?.removeEventListener('abort', onAbort);
        resolve(items);
      };
      const onAbort = (): void => finish([]);
      const waiter: Waiter = {
        resolve: (items) => finish(items),
        timer: setTimeout(() => finish([]), waitMs),
      };
      set.add(waiter);
      if (signal) {
        if (signal.aborted) {
          finish([]);
          return;
        }
        signal.addEventListener('abort', onAbort, { once: true });
      }
    });
  }

  /** Returns false when the id is unknown. Acking twice is fine. */
  ack(id: string): boolean {
    const item = this.items.get(id);
    if (!item) return false;
    if (item.state !== 'acked') {
      item.state = 'acked';
      item.ackedAt = new Date().toISOString();
      delete item.leaseUntil;
    }
    return true;
  }

  get(id: string): OutboxItem | undefined {
    return this.items.get(id);
  }

  list(pkg?: string): OutboxItem[] {
    return [...this.items.values()].filter((i) => pkg === undefined || i.package === pkg);
  }

  waitingPollers(pkg: string): number {
    return this.waiters.get(pkg)?.size ?? 0;
  }

  clear(): void {
    this.items.clear();
  }

  /** Stop timers and release waiting pollers (server shutdown). */
  close(): void {
    for (const t of this.leaseTimers) clearTimeout(t);
    this.leaseTimers.clear();
    for (const set of this.waiters.values()) for (const w of [...set]) w.resolve([]);
    this.waiters.clear();
  }

  /** Hand deliverable items to the oldest waiting poller of this package. */
  private wake(pkg: string): void {
    const set = this.waiters.get(pkg);
    if (!set || set.size === 0) return;
    const first = set.values().next().value as Waiter;
    const items = this.take(pkg);
    if (items.length > 0) first.resolve(items);
  }

  private scheduleLeaseExpiry(pkg: string): void {
    const timer = setTimeout(() => {
      this.leaseTimers.delete(timer);
      this.wake(pkg);
    }, this.leaseMs + 1);
    timer.unref?.();
    this.leaseTimers.add(timer);
  }
}
