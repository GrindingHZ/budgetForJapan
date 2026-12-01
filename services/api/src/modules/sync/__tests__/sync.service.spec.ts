import { Category } from '../../categories/entities/category.entity';
import { CategoriesService } from '../../categories/categories.service';
import { Payment } from '../../payments/entities/payment.entity';
import { PaymentsService } from '../../payments/payments.service';
import { CrowdDirectoryService } from '../../suggestions/crowd-directory.service';
import { User } from '../../users/entities/user.entity';
import { PlanTarget } from '../entities/plan-target.entity';
import { SyncChangeDto } from '../dto/sync.dto';
import { SyncRepository } from '../sync.repository';
import { SyncService } from '../sync.service';

const NOW = new Date('2026-11-30T10:00:00.000Z');
const PID = '0193f6c1-0000-7000-8000-000000000001';
const user = Object.assign(new User(), { id: 'u1' });

const paymentData = (over: Record<string, unknown> = {}) => ({
  amount: '12.50',
  currency: 'MYR',
  type: 'spent',
  ownTransfer: false,
  counterpartyName: 'ZUS Coffee',
  counterpartyKey: 'zus coffee',
  counterpartyClass: 'business',
  categoryId: 'food',
  note: null,
  paidAt: '2026-11-30T04:10:55.000Z',
  source: 'notification',
  sourcePackage: null,
  rawNotificationText: 'raw',
  notificationKey: null,
  dedupKey: 'd1',
  captureFormat: 'known',
  edited: false,
  hiddenFromLeaderboards: false,
  ...over,
});

const change = (over: Partial<SyncChangeDto> = {}): SyncChangeDto => ({
  entity: 'payment',
  op: 'upsert',
  id: PID,
  updatedAt: '2026-11-30T09:00:00.000Z',
  data: paymentData(),
  ...over,
});

function storedPayment(over: Partial<Payment> = {}): Payment {
  return Object.assign(new Payment(), {
    id: PID,
    userId: 'u1',
    amount: '12.50',
    currency: 'MYR',
    type: 'spent',
    ownTransfer: false,
    counterpartyName: 'ZUS Coffee',
    counterpartyKey: 'zus coffee',
    counterpartyClass: 'business',
    categoryId: 'food',
    note: null,
    paidAt: new Date('2026-11-30T04:10:55.000Z'),
    source: 'notification',
    sourcePackage: null,
    rawNotificationText: 'raw',
    notificationKey: null,
    dedupKey: 'd1',
    captureFormat: 'known',
    edited: false,
    hiddenFromLeaderboards: false,
    clientUpdatedAt: new Date('2026-11-30T09:00:00.000Z'),
    deviceId: 'dev-a',
    version: 3,
    changeSeq: '40',
    deletedAt: null,
    createdAt: NOW,
    updatedAt: NOW,
    ...over,
  });
}

describe('SyncService', () => {
  const qr = {
    connect: jest.fn(),
    startTransaction: jest.fn(),
    commitTransaction: jest.fn(),
    rollbackTransaction: jest.fn(),
    release: jest.fn(),
    query: jest.fn(),
    manager: {} as never,
  };
  const manager = { transaction: jest.fn((_iso: string, fn: (m: unknown) => unknown) => fn({})) };
  const repo = {
    dataSourceRef: { createQueryRunner: () => qr, manager },
    lockUser: jest.fn(),
    nextChangeSeq: jest.fn().mockResolvedValue('41'),
    findForUpdate: jest.fn(),
    save: jest.fn((_t: unknown, r: unknown) => Promise.resolve(r)),
    listChangedSince: jest.fn().mockResolvedValue([]),
    watermarkOf: jest.fn().mockResolvedValue(null),
    purgeTombstones: jest.fn().mockResolvedValue({ payments: 1 }),
  } as unknown as jest.Mocked<SyncRepository>;
  const payments = {
    findForUpdate: jest.fn(),
    save: jest.fn((r: Payment) => Promise.resolve(r)),
    listChangedSince: jest.fn().mockResolvedValue([]),
    businessKeysForCategory: jest.fn().mockResolvedValue([]),
  } as unknown as jest.Mocked<PaymentsService>;
  const categories = {
    isKnownCategory: jest.fn().mockResolvedValue(true),
    findForUpdate: jest.fn(),
    save: jest.fn((r: Category) => Promise.resolve(r)),
    listChangedSince: jest.fn().mockResolvedValue([]),
  } as unknown as jest.Mocked<CategoriesService>;
  const crowd = { recomputeVote: jest.fn() } as unknown as jest.Mocked<CrowdDirectoryService>;
  const svc = new SyncService(repo, { now: () => new Date(NOW) }, payments, categories, crowd);

  beforeEach(() => {
    jest.clearAllMocks();
    payments.findForUpdate.mockResolvedValue(null);
    categories.isKnownCategory.mockResolvedValue(true);
    repo.watermarkOf.mockResolvedValue(null);
  });

  const apply = (c: SyncChangeDto, deviceId = 'dev-a') =>
    svc.applyChange('u1', deviceId, c, NOW, {} as never);

  it('inserts a new payment and recomputes the crowd vote (TR-SYN-14)', async () => {
    const r = await apply(change());
    expect(r).toEqual({ id: PID, entity: 'payment', status: 'applied', serverVersion: 1 });
    const saved = payments.save.mock.calls[0][0];
    expect(saved).toMatchObject({
      amount: '12.50',
      changeSeq: '41',
      deviceId: 'dev-a',
      version: 1,
      deletedAt: null,
    });
    expect(crowd.recomputeVote).toHaveBeenCalledWith('u1', 'zus coffee', 'spent', {});
  });

  it("ID_CONFLICT for another user's id", async () => {
    payments.findForUpdate.mockResolvedValue(storedPayment({ userId: 'u2' }));
    await expect(apply(change())).rejects.toMatchObject({ code: 'ID_CONFLICT' });
  });

  it('same / stale / apply decisions', async () => {
    payments.findForUpdate.mockResolvedValue(storedPayment());
    await expect(apply(change())).resolves.toMatchObject({ status: 'applied', serverVersion: 3 });
    expect(payments.save).not.toHaveBeenCalled();
    const stale = await apply(change({ updatedAt: '2026-11-30T08:00:00.000Z' }));
    expect(stale).toMatchObject({
      status: 'stale',
      serverVersion: 3,
      record: { entity: 'payment', id: PID, changeSeq: '40', data: { rawNotificationText: 'raw' } },
    });
    const applied = await apply(
      change({
        updatedAt: '2026-11-30T09:30:00.000Z',
        data: paymentData({ counterpartyKey: 'zus' }),
      }),
    );
    expect(applied).toMatchObject({ status: 'applied', serverVersion: 4 });
    // Old and new key both recomputed.
    expect(crowd.recomputeVote.mock.calls.map((c) => c[1])).toEqual(['zus', 'zus coffee']);
  });

  it('TC-SYN-05: clamps a future updatedAt', async () => {
    await apply(change({ updatedAt: '2026-11-30T11:00:00.000Z' }));
    expect(payments.save.mock.calls[0][0].clientUpdatedAt).toEqual(NOW);
  });

  it('TR-SYN-12 / TC-SYN-10 validation', async () => {
    await expect(apply(change({ id: 'not-a-uuid' }))).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    await expect(apply(change({ data: undefined }))).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    await expect(apply(change({ data: paymentData({ type: 'x' }) }))).rejects.toMatchObject({
      details: { fields: expect.any(Array) },
    });
    await expect(apply(change({ data: paymentData({ amount: '0.00' }) }))).rejects.toMatchObject({
      details: { problems: expect.any(Array) },
    });
    categories.isKnownCategory.mockResolvedValue(false);
    await expect(apply(change())).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    // No category: nothing to look up.
    await expect(apply(change({ data: paymentData({ categoryId: null }) }))).resolves.toMatchObject(
      { status: 'applied' },
    );
  });

  it('deletes: tombstone, unknown id, default category refused', async () => {
    await expect(apply(change({ op: 'delete', data: undefined }))).resolves.toEqual({
      id: PID,
      entity: 'payment',
      status: 'applied',
      serverVersion: null,
    });
    payments.findForUpdate.mockResolvedValue(storedPayment());
    await apply(change({ op: 'delete', data: undefined, updatedAt: '2026-11-30T09:10:00.000Z' }));
    expect(payments.save.mock.calls[0][0].deletedAt).toEqual(new Date('2026-11-30T09:10:00.000Z'));
    await expect(
      apply(change({ entity: 'category', op: 'delete', id: 'food', data: undefined })),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
  });

  it('category: type cannot change; canonical change recomputes votes', async () => {
    const cat = Object.assign(new Category(), {
      userId: 'u1',
      id: '0193f6c1-0000-7000-8000-0000000000aa',
      name: 'Kopi',
      type: 'spent',
      bucket: 'wants',
      countsAsIncome: false,
      canonicalId: 'food',
      colorHex: '#E5483B',
      isDefault: false,
      archived: false,
      sortOrder: 1,
      clientUpdatedAt: new Date('2026-11-01T00:00:00Z'),
      deviceId: 'dev-a',
      version: 1,
      changeSeq: '5',
      deletedAt: null,
    });
    categories.findForUpdate.mockResolvedValue(cat);
    const data = {
      name: 'Kopi',
      type: 'received',
      bucket: null,
      countsAsIncome: false,
      canonicalId: null,
      colorHex: '#E5483B',
      archived: false,
      sortOrder: 1,
    };
    await expect(apply(change({ entity: 'category', id: cat.id, data }))).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    payments.businessKeysForCategory.mockResolvedValue([{ counterpartyKey: 'k', type: 'spent' }]);
    await apply(
      change({
        entity: 'category',
        id: cat.id,
        data: { ...data, type: 'spent', bucket: 'wants', canonicalId: 'groceries' },
      }),
    );
    expect(crowd.recomputeVote).toHaveBeenCalledWith('u1', 'k', 'spent', {});
    crowd.recomputeVote.mockClear();
    await apply(
      change({
        entity: 'category',
        id: cat.id,
        updatedAt: '2026-11-30T09:59:00.000Z',
        data: { ...data, type: 'spent', bucket: 'wants', canonicalId: 'food', name: 'Kopi 2' },
      }),
    );
    expect(crowd.recomputeVote).not.toHaveBeenCalled();
    categories.findForUpdate.mockResolvedValue(null);
    await expect(apply(change({ entity: 'category', id: 'bad id', data }))).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
  });

  it('plan_targets, my_account and override adapters', async () => {
    repo.findForUpdate.mockResolvedValue(null);
    await expect(
      apply(
        change({
          entity: 'plan_targets',
          id: 'plan',
          data: { needsPct: 50, wantsPct: 30, savingsPct: 20 },
        }),
      ),
    ).resolves.toMatchObject({ status: 'applied' });
    await expect(
      apply(
        change({
          entity: 'plan_targets',
          id: 'other',
          data: { needsPct: 50, wantsPct: 30, savingsPct: 20 },
        }),
      ),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    await expect(
      apply(
        change({
          entity: 'plan_targets',
          id: 'plan',
          data: { needsPct: 60, wantsPct: 30, savingsPct: 20 },
        }),
      ),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    await expect(
      apply(
        change({ entity: 'my_account', id: PID, data: { counterpartyKey: 'tng', label: 'TNG' } }),
      ),
    ).resolves.toMatchObject({ status: 'applied' });
    await expect(
      apply(
        change({ entity: 'my_account', id: 'x', data: { counterpartyKey: 'tng', label: 'TNG' } }),
      ),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    await expect(
      apply(change({ entity: 'counterparty_override', id: 'ali', data: { class: 'person' } })),
    ).resolves.toMatchObject({ status: 'applied' });
    await expect(
      apply(
        change({
          entity: 'counterparty_override',
          id: 'ali',
          data: { class: 'person', counterpartyKey: 'bob' },
        }),
      ),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    await expect(
      apply(change({ entity: 'counterparty_override', id: ' ', data: { class: 'person' } })),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    const plan = Object.assign(new PlanTarget(), {
      userId: 'u1',
      id: 'plan',
      needsPct: 50,
      wantsPct: 30,
      savingsPct: 20,
      clientUpdatedAt: new Date('2026-01-01'),
      deviceId: 'd',
      version: 2,
      changeSeq: '7',
      deletedAt: null,
    });
    repo.findForUpdate.mockResolvedValue(plan);
    await expect(
      apply(
        change({
          entity: 'plan_targets',
          id: 'plan',
          data: { needsPct: 40, wantsPct: 40, savingsPct: 20 },
        }),
      ),
    ).resolves.toMatchObject({ serverVersion: 3 });
  });

  it('push: one savepoint per change; failures become rejected results', async () => {
    payments.findForUpdate.mockRejectedValueOnce(new Error('db down'));
    const res = await svc.push(user, {
      deviceId: 'dev-a',
      changes: [change(), change({ id: 'bad' })],
    });
    expect(res.results.map((r) => [r.status, r.error?.code])).toEqual([
      ['rejected', 'INTERNAL'],
      ['rejected', 'VALIDATION_FAILED'],
    ]);
    expect(qr.query.mock.calls.map((c) => c[0])).toEqual([
      'SAVEPOINT sync_change',
      'ROLLBACK TO SAVEPOINT sync_change',
      'SAVEPOINT sync_change',
      'ROLLBACK TO SAVEPOINT sync_change',
    ]);
    expect(repo.lockUser).toHaveBeenCalledWith('u1', qr.manager);
    expect(qr.commitTransaction).toHaveBeenCalled();
    await svc.push(user, { deviceId: 'dev-a', changes: [change()] });
    expect(qr.query).toHaveBeenLastCalledWith('RELEASE SAVEPOINT sync_change');
    repo.lockUser.mockRejectedValueOnce(new Error('lock'));
    await expect(svc.push(user, { deviceId: 'dev-a', changes: [] })).rejects.toThrow('lock');
    expect(qr.rollbackTransaction).toHaveBeenCalled();
  });

  it('pull: merges entities, pages, and asks for a full re-pull (TC-SYN-07, TC-SYN-11)', async () => {
    payments.listChangedSince.mockResolvedValueOnce([
      storedPayment({ changeSeq: '3' }),
      storedPayment({ changeSeq: '9' }),
    ]);
    repo.listChangedSince.mockResolvedValueOnce([
      Object.assign(new PlanTarget(), {
        userId: 'u1',
        id: 'plan',
        needsPct: 50,
        wantsPct: 30,
        savingsPct: 20,
        clientUpdatedAt: NOW,
        deviceId: 'd',
        version: 1,
        changeSeq: '5',
        deletedAt: null,
      }),
    ]);
    const page = await svc.pull(user, { since: '2', limit: 2 });
    expect(page.changes.map((c) => c.changeSeq)).toEqual(['3', '5']);
    expect(page).toMatchObject({ nextCursor: '5', hasMore: true, fullResync: false });

    repo.watermarkOf.mockResolvedValueOnce(10n);
    await expect(svc.pull(user, { since: '2' })).resolves.toEqual({
      changes: [],
      nextCursor: '0',
      hasMore: false,
      fullResync: true,
    });

    repo.watermarkOf.mockResolvedValueOnce(10n);
    const full = await svc.pull(user, {});
    expect(full).toMatchObject({ nextCursor: '0.10', fullResync: false });
    const acked = await svc.pull(user, { since: '4.10' });
    expect(acked.nextCursor).toBe('4.10');
  });

  it('purgeTombstones uses the 90-day cutoff', async () => {
    await svc.purgeTombstones(NOW);
    expect(repo.purgeTombstones).toHaveBeenCalledWith(new Date('2026-09-01T10:00:00.000Z'));
  });
});
