import { Column, Entity, PrimaryColumn } from 'typeorm';
import { SyncedEntity } from '../../../database/base.entity';
import type { Bucket, CategoryType } from '../categories.rules';

/** A user's category. PK (user_id, id): default ids are canonical slugs shared by every user. */
@Entity('categories')
export class Category extends SyncedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  /** Canonical slug for defaults (`food`), UUID v7 for custom categories. */
  @PrimaryColumn({ type: 'text' })
  id!: string;

  @Column({ type: 'text' })
  name!: string;

  @Column({ type: 'text' })
  type!: CategoryType;

  /** Spent categories only (BR-CAT-02). */
  @Column({ type: 'text', nullable: true })
  bucket!: Bucket | null;

  /** Received categories only (BR-CAT-03). */
  @Column({ type: 'boolean', default: false })
  countsAsIncome!: boolean;

  /** Default slug this category works like (BR-CAT-04); null = personal. */
  @Column({ type: 'text', nullable: true })
  canonicalId!: string | null;

  @Column({ type: 'text' })
  colorHex!: string;

  @Column({ type: 'boolean', default: false })
  isDefault!: boolean;

  @Column({ type: 'boolean', default: false })
  archived!: boolean;

  @Column({ type: 'integer', default: 0 })
  sortOrder!: number;
}
