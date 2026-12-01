import { Column, Entity, Index, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

/** Snapshot of one saved payment (BR-PST-02/05). Raw notification text is never copied. */
@Entity('posts')
@Index('ix_posts_author_created', ['authorId', 'createdAt'])
export class Post extends TimestampedEntity {
  /** UUID v7 chosen by the client (TR-API-02). */
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  authorId!: string;

  /** Set null when the payment row is purged; the snapshot stays. */
  @Column({ type: 'uuid', nullable: true })
  paymentId!: string | null;

  @Column({ type: 'numeric', precision: 14, scale: 2 })
  amount!: string;

  @Column({ type: 'text', default: 'MYR' })
  currency!: string;

  @Column({ type: 'text' })
  type!: 'spent' | 'received';

  @Column({ type: 'text' })
  counterpartyName!: string;

  /** Null = Uncategorized. */
  @Column({ type: 'text', nullable: true })
  categoryName!: string | null;

  @Column({ type: 'text', nullable: true })
  categoryCanonicalId!: string | null;

  @Column({ type: 'text', nullable: true })
  colorHex!: string | null;

  /** Payment date in MYT (date only, BR-PST-02). */
  @Column({ type: 'date' })
  paidOn!: string;

  @Column({ type: 'text', nullable: true })
  caption!: string | null;

  @Column({ type: 'text', nullable: true })
  photoKey!: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  deletedAt!: Date | null;
}
