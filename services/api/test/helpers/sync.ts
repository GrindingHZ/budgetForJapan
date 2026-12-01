import { randomUUID } from 'node:crypto';

export function paymentData(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    amount: '12.50',
    currency: 'MYR',
    type: 'spent',
    ownTransfer: false,
    counterpartyName: 'Jaya Grocer',
    counterpartyKey: 'jaya grocer',
    counterpartyClass: 'business',
    categoryId: 'groceries',
    note: null,
    paidAt: '2026-11-30T04:10:55.000Z',
    source: 'notification',
    sourcePackage: 'com.maybank2u.life',
    rawNotificationText: 'You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA',
    notificationKey: '0|com.maybank2u.life|1|null|10001',
    dedupKey: randomUUID(),
    captureFormat: 'known',
    edited: false,
    hiddenFromLeaderboards: false,
    ...overrides,
  };
}

export function upsert(
  entity: string,
  id: string,
  data: Record<string, unknown>,
  updatedAt = new Date().toISOString(),
) {
  return { entity, op: 'upsert', id, updatedAt, data };
}

export function del(entity: string, id: string, updatedAt = new Date().toISOString()) {
  return { entity, op: 'delete', id, updatedAt };
}

/** A UUID v7-shaped id (time-ordered prefix) like the phone makes. */
export function uuidv7(): string {
  const ms = Date.now().toString(16).padStart(12, '0');
  const r = randomUUID().replace(/-/g, '');
  return `${ms.slice(0, 8)}-${ms.slice(8, 12)}-7${r.slice(13, 16)}-${((parseInt(r[16], 16) & 0x3) | 0x8).toString(16)}${r.slice(17, 20)}-${r.slice(20, 32)}`;
}
