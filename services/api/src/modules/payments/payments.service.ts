import { Injectable } from '@nestjs/common';
import { EntityManager } from 'typeorm';
import { Payment } from './entities/payment.entity';
import { PaymentsRepository } from './payments.repository';

/**
 * Payment data access for other modules (sync, posts, leaderboard, insights). TR-BE-01: other
 * modules use this service, never the repository.
 */
@Injectable()
export class PaymentsService {
  constructor(private readonly repo: PaymentsRepository) {}

  findById(id: string, manager?: EntityManager): Promise<Payment | null> {
    return this.repo.findById(id, manager);
  }

  findForUpdate(id: string, manager: EntityManager): Promise<Payment | null> {
    return this.repo.findForUpdate(id, manager);
  }

  /** The caller's own, not deleted payment, or null (callers answer 404). */
  async findOwnedLive(
    userId: string,
    id: string,
    manager?: EntityManager,
  ): Promise<Payment | null> {
    const row = await this.repo.findOwned(userId, id, manager);
    return row && row.deletedAt === null ? row : null;
  }

  save(row: Payment, manager: EntityManager): Promise<Payment> {
    return this.repo.save(row, manager);
  }

  listChangedSince(userId: string, since: string, limit: number, manager?: EntityManager) {
    return this.repo.listChangedSince(userId, since, limit, manager);
  }

  businessKeysForCategory(userId: string, categoryId: string, manager?: EntityManager) {
    return this.repo.businessKeysForCategory(userId, categoryId, manager);
  }
}
