import { Column, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

export const POST_AUDIENCES = ['friends', 'group'] as const;
export type PostAudienceKind = (typeof POST_AUDIENCES)[number];

/**
 * One audience of a post (BR-PST-04). group_id is null for friends. Uniqueness of
 * (post, audience, group) is enforced by two partial unique indexes in the migration, so a
 * surrogate id is the primary key.
 */
@Entity('post_audiences')
@Index('ix_post_audiences_group', ['groupId'])
export class PostAudience extends TimestampedEntity {
  @PrimaryGeneratedColumn({ type: 'bigint' })
  id!: string;

  @Column('uuid')
  postId!: string;

  @Column({ type: 'text' })
  audience!: PostAudienceKind;

  @Column({ type: 'uuid', nullable: true })
  groupId!: string | null;
}
