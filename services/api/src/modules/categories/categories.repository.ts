import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { Category } from './entities/category.entity';

@Injectable()
export class CategoriesRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  /** Inserts rows that do not exist yet; existing ones (possibly edited) are left alone. */
  async insertIfMissing(rows: Partial<Category>[], manager?: EntityManager): Promise<void> {
    if (rows.length === 0) return;
    await this.m(manager)
      .createQueryBuilder()
      .insert()
      .into(Category)
      .values(rows)
      .orIgnore()
      .execute();
  }

  findOne(userId: string, id: string, manager?: EntityManager): Promise<Category | null> {
    return this.m(manager).findOne(Category, { where: { userId, id } });
  }

  findForUpdate(userId: string, id: string, manager: EntityManager): Promise<Category | null> {
    return manager.findOne(Category, {
      where: { userId, id },
      lock: { mode: 'pessimistic_write' },
    });
  }

  save(row: Category, manager: EntityManager): Promise<Category> {
    return manager.save(Category, row);
  }

  listChangedSince(
    userId: string,
    since: string,
    limit: number,
    manager?: EntityManager,
  ): Promise<Category[]> {
    return this.m(manager)
      .createQueryBuilder(Category, 'c')
      .where('c.userId = :userId AND c.changeSeq > :since', { userId, since })
      .orderBy('c.changeSeq', 'ASC')
      .limit(limit)
      .getMany();
  }

  listActive(userId: string, manager?: EntityManager): Promise<Category[]> {
    return this.m(manager)
      .createQueryBuilder(Category, 'c')
      .where('c.userId = :userId AND c.deletedAt IS NULL', { userId })
      .orderBy('c.sortOrder', 'ASC')
      .getMany();
  }
}
