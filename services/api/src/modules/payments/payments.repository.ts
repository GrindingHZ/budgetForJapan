import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { Payment } from './entities/payment.entity';

@Injectable()
export class PaymentsRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  /** By id only: the PK is global, so the caller checks the owner (ID_CONFLICT / 404). */
  findById(id: string, manager?: EntityManager): Promise<Payment | null> {
    return this.m(manager).findOne(Payment, { where: { id } });
  }

  findForUpdate(id: string, manager: EntityManager): Promise<Payment | null> {
    return manager.findOne(Payment, { where: { id }, lock: { mode: 'pessimistic_write' } });
  }

  /** The caller's own payment (TR-SEC-01: another user's id is simply not found). */
  findOwned(userId: string, id: string, manager?: EntityManager): Promise<Payment | null> {
    return this.m(manager).findOne(Payment, { where: { id, userId } });
  }

  save(row: Payment, manager: EntityManager): Promise<Payment> {
    return manager.save(Payment, row);
  }

  listChangedSince(
    userId: string,
    since: string,
    limit: number,
    manager?: EntityManager,
  ): Promise<Payment[]> {
    return this.m(manager)
      .createQueryBuilder(Payment, 'p')
      .where('p.userId = :userId AND p.changeSeq > :since', { userId, since })
      .orderBy('p.changeSeq', 'ASC')
      .limit(limit)
      .getMany();
  }

  /** Category ids in use for a user's live payments with a given category (crowd recompute). */
  async businessKeysForCategory(
    userId: string,
    categoryId: string,
    manager?: EntityManager,
  ): Promise<{ counterpartyKey: string; type: 'spent' | 'received' }[]> {
    const rows: { counterparty_key: string; type: 'spent' | 'received' }[] = await this.m(
      manager,
    ).query(
      `SELECT DISTINCT counterparty_key, type FROM payments
        WHERE user_id = $1 AND category_id = $2 AND counterparty_class = 'business'
          AND deleted_at IS NULL`,
      [userId, categoryId],
    );
    return rows.map((r) => ({ counterpartyKey: r.counterparty_key, type: r.type }));
  }
}
