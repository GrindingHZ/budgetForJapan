import { Column, Entity, Index } from 'typeorm';
import { BaseEntity } from '../../../database/base.entity';

/** BR-GRP-01/02. Code like GRP-7KQ2, unique. */
@Entity('groups')
export class Group extends BaseEntity {
  @Column({ type: 'text' })
  name!: string;

  @Index('ix_groups_owner')
  @Column('uuid')
  ownerId!: string;

  @Column({ type: 'text', unique: true })
  code!: string;

  @Column({ type: 'timestamptz' })
  codeCreatedAt!: Date;
}
