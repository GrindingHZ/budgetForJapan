import { EntityManager } from 'typeorm';
import {
  Bucket,
  categoryProblems,
  CategoryType,
  currentCategoryId,
  effectiveCanonicalId,
  isDefaultCategoryId,
} from '../../categories/categories.rules';
import { CategoriesService } from '../../categories/categories.service';
import { Category } from '../../categories/entities/category.entity';
import { PaymentsService } from '../../payments/payments.service';
import { CrowdDirectoryService } from '../../suggestions/crowd-directory.service';
import { CategorySyncDataDto } from '../dto/sync-data.dto';
import { bool, int, str, strOrNull, SyncAdapter, UUID_PATTERN } from './sync-adapter';

export class CategoryAdapter implements SyncAdapter<Category> {
  readonly entity = 'category' as const;
  readonly dataClass = CategorySyncDataDto;

  constructor(
    private readonly categories: CategoriesService,
    private readonly payments: PaymentsService,
    private readonly crowd: CrowdDirectoryService,
  ) {}

  idProblem(id: string): string | null {
    return isDefaultCategoryId(id) || UUID_PATTERN.test(id)
      ? null
      : 'category id must be a default slug or a UUID';
  }

  async loadForUpdate(userId: string, id: string, m: EntityManager) {
    const row = await this.categories.findForUpdate(userId, id, m);
    return row ? { row, ownerId: row.userId } : null;
  }

  dataProblems(id: string, d: Record<string, unknown>): string[] {
    return categoryProblems({
      id,
      name: str(d, 'name'),
      type: str(d, 'type') as CategoryType,
      bucket: (strOrNull(d, 'bucket') as Bucket | null) ?? null,
      countsAsIncome: bool(d, 'countsAsIncome'),
      canonicalId: currentCategoryId(strOrNull(d, 'canonicalId')),
      colorHex: str(d, 'colorHex'),
    });
  }

  async dbProblems(_u: string, _id: string, d: Record<string, unknown>, existing: Category | null) {
    // BR-CAT-01: a category never switches between Spent and Received.
    if (existing && existing.deletedAt === null && existing.type !== str(d, 'type')) {
      return ['a category cannot change type'];
    }
    return [];
  }

  /** BR-CAT-05: default categories can be renamed but not deleted. */
  deleteProblems(id: string): string[] {
    return isDefaultCategoryId(id) ? ['default categories cannot be deleted'] : [];
  }

  build(
    userId: string,
    id: string,
    d: Record<string, unknown>,
    existing: Category | null,
  ): Category {
    const isDefault = isDefaultCategoryId(id);
    return Object.assign(new Category(), existing ?? {}, {
      userId,
      id,
      name: str(d, 'name').trim(),
      type: str(d, 'type'),
      bucket: strOrNull(d, 'bucket'),
      countsAsIncome: bool(d, 'countsAsIncome'),
      canonicalId: isDefault ? id : currentCategoryId(strOrNull(d, 'canonicalId')),
      colorHex: str(d, 'colorHex'),
      isDefault,
      archived: isDefault ? false : bool(d, 'archived'),
      sortOrder: int(d, 'sortOrder'),
      deletedAt: null,
    } as Partial<Category>);
  }

  copy(existing: Category): Category {
    return Object.assign(new Category(), existing);
  }

  save(row: Category, m: EntityManager) {
    return this.categories.save(row, m);
  }

  recordId(row: Category): string {
    return row.id;
  }

  toData(c: Category): Record<string, unknown> {
    return {
      name: c.name,
      type: c.type,
      bucket: c.bucket,
      countsAsIncome: c.countsAsIncome,
      canonicalId: c.canonicalId,
      colorHex: c.colorHex,
      isDefault: c.isDefault,
      archived: c.archived,
      sortOrder: c.sortOrder,
    };
  }

  listChangedSince(userId: string, since: string, limit: number, m: EntityManager) {
    return this.categories.listChangedSince(userId, since, limit, m);
  }

  /** A new canonical link or a delete changes the crowd votes of payments in this category. */
  async afterWrite(userId: string, before: Category | null, after: Category, m: EntityManager) {
    if (!before) return;
    const canonicalBefore = before.deletedAt ? null : effectiveCanonicalId(before);
    const canonicalAfter = after.deletedAt ? null : effectiveCanonicalId(after);
    if (canonicalBefore === canonicalAfter) return;
    for (const k of await this.payments.businessKeysForCategory(userId, after.id, m)) {
      await this.crowd.recomputeVote(userId, k.counterpartyKey, k.type, m);
    }
  }
}
