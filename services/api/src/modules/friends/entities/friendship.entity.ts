import { Entity, Index, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

/** Mutual friendship, stored once with user_a_id < user_b_id (CHECK in the migration). */
@Entity('friendships')
@Index('ix_friendships_user_b', ['userBId'])
export class Friendship extends TimestampedEntity {
  @PrimaryColumn('uuid')
  userAId!: string;

  @PrimaryColumn('uuid')
  userBId!: string;
}
