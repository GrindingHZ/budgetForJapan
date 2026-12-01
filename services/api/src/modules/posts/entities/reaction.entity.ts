import { Column, Entity, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

export const REACTION_KINDS = ['like', 'wow', 'same', 'ouch', 'smart'] as const;
export type ReactionKind = (typeof REACTION_KINDS)[number];

/** One reaction per viewer per post (BR-REA-01). */
@Entity('reactions')
export class Reaction extends TimestampedEntity {
  @PrimaryColumn('uuid')
  postId!: string;

  @PrimaryColumn('uuid')
  userId!: string;

  @Column({ type: 'text' })
  kind!: ReactionKind;
}
