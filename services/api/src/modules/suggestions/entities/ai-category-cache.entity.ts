import { Column, CreateDateColumn, Entity, PrimaryColumn, UpdateDateColumn } from 'typeorm';

/** Shared AI guess cache per key + type, 30-day expiry (BR-AIG-05). */
@Entity('ai_category_cache')
export class AiCategoryCache {
  @PrimaryColumn({ type: 'text' })
  counterpartyKey!: string;

  @PrimaryColumn({ type: 'text' })
  type!: 'spent' | 'received';

  /** Null when the model gave no usable answer (cached too, so it is not asked again). */
  @Column({ type: 'text', nullable: true })
  canonicalId!: string | null;

  @Column({ type: 'numeric', precision: 4, scale: 3, nullable: true })
  confidence!: string | null;

  @Column({ type: 'text' })
  model!: string;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;
}
