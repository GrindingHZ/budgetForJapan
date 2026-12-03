import { EntityManager } from 'typeorm';
import { normalizeMoney } from '../../../common/money/money.rules';
import { currentCategoryId } from '../../categories/categories.rules';
import { CategoriesService } from '../../categories/categories.service';
import { Payment } from '../../payments/entities/payment.entity';
import { crowdKeysToRecompute, paymentProblems, PaymentType } from '../../payments/payments.rules';
import { PaymentsService } from '../../payments/payments.service';
import { CrowdDirectoryService } from '../../suggestions/crowd-directory.service';
import { PaymentSyncDataDto } from '../dto/sync-data.dto';
import { bool, str, strOrNull, SyncAdapter, UUID_PATTERN } from './sync-adapter';

export class PaymentAdapter implements SyncAdapter<Payment> {
  readonly entity = 'payment' as const;
  readonly dataClass = PaymentSyncDataDto;

  constructor(
    private readonly payments: PaymentsService,
    private readonly categories: CategoriesService,
    private readonly crowd: CrowdDirectoryService,
  ) {}

  idProblem(id: string): string | null {
    return UUID_PATTERN.test(id) ? null : 'payment id must be a UUID';
  }

  async loadForUpdate(_userId: string, id: string, m: EntityManager) {
    const row = await this.payments.findForUpdate(id, m);
    return row ? { row, ownerId: row.userId } : null;
  }

  dataProblems(_id: string, data: Record<string, unknown>): string[] {
    return paymentProblems({
      amount: str(data, 'amount'),
      currency: str(data, 'currency'),
      counterpartyName: str(data, 'counterpartyName'),
      counterpartyKey: str(data, 'counterpartyKey'),
      rawNotificationText: strOrNull(data, 'rawNotificationText'),
      note: strOrNull(data, 'note'),
    });
  }

  async dbProblems(
    userId: string,
    _id: string,
    data: Record<string, unknown>,
    _e: Payment | null,
    m: EntityManager,
  ) {
    const categoryId = currentCategoryId(strOrNull(data, 'categoryId'));
    if (categoryId === null) return [];
    const type = str(data, 'type') as PaymentType;
    // TR-SYN-12 / TC-SYN-10: unknown category (or one of the other type) is rejected.
    const known = await this.categories.isKnownCategory(userId, categoryId, type, m);
    return known ? [] : [`categoryId ${categoryId} is not a known ${type} category`];
  }

  deleteProblems(): string[] {
    return [];
  }

  build(userId: string, id: string, d: Record<string, unknown>, existing: Payment | null): Payment {
    return Object.assign(new Payment(), existing ?? {}, {
      id,
      userId,
      amount: normalizeMoney(str(d, 'amount')),
      currency: str(d, 'currency'),
      type: str(d, 'type'),
      ownTransfer: bool(d, 'ownTransfer'),
      counterpartyName: str(d, 'counterpartyName'),
      counterpartyKey: str(d, 'counterpartyKey'),
      counterpartyClass: str(d, 'counterpartyClass'),
      categoryId: currentCategoryId(strOrNull(d, 'categoryId')),
      note: strOrNull(d, 'note'),
      paidAt: new Date(str(d, 'paidAt')),
      source: str(d, 'source'),
      sourcePackage: strOrNull(d, 'sourcePackage'),
      rawNotificationText: strOrNull(d, 'rawNotificationText'),
      notificationKey: strOrNull(d, 'notificationKey'),
      dedupKey: str(d, 'dedupKey'),
      captureFormat: str(d, 'captureFormat'),
      edited: bool(d, 'edited'),
      hiddenFromLeaderboards: bool(d, 'hiddenFromLeaderboards'),
      deletedAt: null,
    } as Partial<Payment>);
  }

  copy(existing: Payment): Payment {
    return Object.assign(new Payment(), existing);
  }

  save(row: Payment, m: EntityManager): Promise<Payment> {
    return this.payments.save(row, m);
  }

  recordId(row: Payment): string {
    return row.id;
  }

  toData(p: Payment): Record<string, unknown> {
    return {
      amount: normalizeMoney(p.amount),
      currency: p.currency,
      type: p.type,
      ownTransfer: p.ownTransfer,
      counterpartyName: p.counterpartyName,
      counterpartyKey: p.counterpartyKey,
      counterpartyClass: p.counterpartyClass,
      categoryId: p.categoryId,
      note: p.note,
      paidAt: p.paidAt.toISOString(),
      source: p.source,
      sourcePackage: p.sourcePackage,
      rawNotificationText: p.rawNotificationText,
      notificationKey: p.notificationKey,
      dedupKey: p.dedupKey,
      captureFormat: p.captureFormat,
      edited: p.edited,
      hiddenFromLeaderboards: p.hiddenFromLeaderboards,
      createdAt: p.createdAt?.toISOString() ?? null,
    };
  }

  listChangedSince(userId: string, since: string, limit: number, m: EntityManager) {
    return this.payments.listChangedSince(userId, since, limit, m);
  }

  /** TR-SYN-14: recompute the crowd vote for the new key and for the old one if it changed. */
  async afterWrite(userId: string, before: Payment | null, after: Payment, m: EntityManager) {
    for (const k of crowdKeysToRecompute(before, after)) {
      await this.crowd.recomputeVote(userId, k.counterpartyKey, k.type, m);
    }
  }
}
