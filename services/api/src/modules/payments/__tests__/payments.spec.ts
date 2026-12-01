import { Payment } from '../entities/payment.entity';
import { crowdKeysToRecompute, paymentProblems } from '../payments.rules';
import { PaymentsRepository } from '../payments.repository';
import { PaymentsService } from '../payments.service';

describe('payments.rules (TR-SYN-12, TR-SYN-14)', () => {
  const ok = {
    amount: '12.50',
    currency: 'MYR',
    counterpartyName: 'Jaya Grocer',
    counterpartyKey: 'jaya grocer',
    rawNotificationText: null,
    note: null,
  };

  it('validates amount, currency and lengths', () => {
    expect(paymentProblems(ok)).toEqual([]);
    expect(paymentProblems({ ...ok, amount: '0.00' })).toHaveLength(1);
    expect(paymentProblems({ ...ok, amount: '1.5' })).toHaveLength(1);
    expect(paymentProblems({ ...ok, currency: 'SGD' })).toEqual(['currency must be MYR']);
    expect(paymentProblems({ ...ok, counterpartyName: 'x'.repeat(121) })).toHaveLength(1);
    expect(paymentProblems({ ...ok, counterpartyKey: 'x'.repeat(121) })).toHaveLength(1);
    expect(paymentProblems({ ...ok, rawNotificationText: 'x'.repeat(4001) })).toHaveLength(1);
    expect(paymentProblems({ ...ok, rawNotificationText: 'x'.repeat(4000) })).toEqual([]);
    expect(paymentProblems({ ...ok, note: 'x'.repeat(501) })).toHaveLength(1);
  });

  it('recomputes the new business key and the old one when it changed', () => {
    const biz = (k: string, type: 'spent' | 'received' = 'spent') => ({
      counterpartyKey: k,
      type,
      counterpartyClass: 'business' as const,
    });
    expect(crowdKeysToRecompute(null, biz('a'))).toEqual([{ counterpartyKey: 'a', type: 'spent' }]);
    expect(crowdKeysToRecompute(biz('a'), biz('a'))).toEqual([
      { counterpartyKey: 'a', type: 'spent' },
    ]);
    expect(crowdKeysToRecompute(biz('a'), biz('b'))).toEqual([
      { counterpartyKey: 'b', type: 'spent' },
      { counterpartyKey: 'a', type: 'spent' },
    ]);
    expect(crowdKeysToRecompute(biz('a'), { ...biz('a'), counterpartyClass: 'person' })).toEqual([
      { counterpartyKey: 'a', type: 'spent' },
    ]);
    expect(crowdKeysToRecompute(null, { ...biz('a'), counterpartyClass: 'person' })).toEqual([]);
    expect(crowdKeysToRecompute(null, biz(''))).toEqual([]);
    expect(crowdKeysToRecompute(biz('a', 'received'), biz('a'))).toHaveLength(2);
  });
});

describe('PaymentsService', () => {
  const repo = {
    findById: jest.fn(),
    findForUpdate: jest.fn(),
    findOwned: jest.fn(),
    save: jest.fn(),
    listChangedSince: jest.fn(),
    businessKeysForCategory: jest.fn(),
  } as unknown as jest.Mocked<PaymentsRepository>;
  const svc = new PaymentsService(repo);

  it('findOwnedLive hides deleted and foreign payments (TR-SEC-01)', async () => {
    repo.findOwned.mockResolvedValueOnce(null);
    await expect(svc.findOwnedLive('u1', 'p1')).resolves.toBeNull();
    repo.findOwned.mockResolvedValueOnce(Object.assign(new Payment(), { deletedAt: new Date() }));
    await expect(svc.findOwnedLive('u1', 'p1')).resolves.toBeNull();
    const live = Object.assign(new Payment(), { deletedAt: null });
    repo.findOwned.mockResolvedValueOnce(live);
    await expect(svc.findOwnedLive('u1', 'p1')).resolves.toBe(live);
  });

  it('delegates', async () => {
    const m = {} as never;
    await svc.findById('p');
    await svc.findForUpdate('p', m);
    await svc.save(new Payment(), m);
    await svc.listChangedSince('u', '1', 5);
    await svc.businessKeysForCategory('u', 'food');
    expect(repo.findById).toHaveBeenCalledWith('p', undefined);
    expect(repo.businessKeysForCategory).toHaveBeenCalledWith('u', 'food', undefined);
  });
});
