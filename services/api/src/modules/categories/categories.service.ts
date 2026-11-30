import { Injectable } from '@nestjs/common';
import { EntityManager } from 'typeorm';
import {
  CategoryType,
  DEFAULT_CATEGORIES,
  effectiveCanonicalId,
  getDefaultCategory,
} from './categories.rules';
import { CategoriesRepository } from './categories.repository';
import { Category } from './entities/category.entity';

/** Server-side seed time for default categories: any client edit is later and wins LWW. */
export const DEFAULTS_SEEDED_AT = new Date('1970-01-01T00:00:00.000Z');
export const SERVER_DEVICE_ID = 'server';

@Injectable()
export class CategoriesService {
  constructor(private readonly repo: CategoriesRepository) {}

  /**
   * Creates the 17 default categories for a new user (spec 5.1). They carry the epoch as
   * client updatedAt, so the phone's own copy always wins a merge (TR-SYN-05).
   */
  async ensureDefaults(userId: string, manager?: EntityManager): Promise<void> {
    const rows: Partial<Category>[] = DEFAULT_CATEGORIES.map((d) => ({
      userId,
      id: d.id,
      name: d.name,
      type: d.type,
      bucket: d.bucket,
      countsAsIncome: d.countsAsIncome,
      canonicalId: d.id,
      colorHex: d.colorHex,
      isDefault: true,
      archived: false,
      sortOrder: d.sortOrder,
      clientUpdatedAt: DEFAULTS_SEEDED_AT,
      deviceId: SERVER_DEVICE_ID,
      version: 1,
    }));
    await this.repo.insertIfMissing(rows, manager);
  }

  findOne(userId: string, id: string, manager?: EntityManager): Promise<Category | null> {
    return this.repo.findOne(userId, id, manager);
  }

  findForUpdate(userId: string, id: string, manager: EntityManager): Promise<Category | null> {
    return this.repo.findForUpdate(userId, id, manager);
  }

  save(row: Category, manager: EntityManager): Promise<Category> {
    return this.repo.save(row, manager);
  }

  listChangedSince(userId: string, since: string, limit: number, manager?: EntityManager) {
    return this.repo.listChangedSince(userId, since, limit, manager);
  }

  listActive(userId: string, manager?: EntityManager): Promise<Category[]> {
    return this.repo.listActive(userId, manager);
  }

  /**
   * TR-SYN-12: a payment's category must be a known, not deleted category of the same type.
   * A default slug is known even before the phone synced its categories.
   */
  async isKnownCategory(
    userId: string,
    categoryId: string,
    type: CategoryType,
    manager?: EntityManager,
  ): Promise<boolean> {
    const row = await this.repo.findOne(userId, categoryId, manager);
    if (row) return row.deletedAt === null && row.type === type;
    return getDefaultCategory(categoryId)?.type === type;
  }

  /** Canonical id of a user's category, or null for personal / unknown categories. */
  async canonicalIdOf(
    userId: string,
    categoryId: string,
    manager?: EntityManager,
  ): Promise<string | null> {
    const row = await this.repo.findOne(userId, categoryId, manager);
    if (row) return row.deletedAt === null ? effectiveCanonicalId(row) : null;
    return getDefaultCategory(categoryId)?.id ?? null;
  }
}
