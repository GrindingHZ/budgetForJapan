import { Column, Entity, Index } from 'typeorm';
import { BaseEntity } from '../../../database/base.entity';

export const USER_STATUSES = ['active', 'deleting'] as const;
export type UserStatus = (typeof USER_STATUSES)[number];

@Entity('users')
export class User extends BaseEntity {
  /** Clerk user id; `dev_<username>` for users created by dev auth. */
  @Index('uq_users_clerk_user_id', { unique: true })
  @Column({ type: 'text' })
  clerkUserId!: string;

  @Column({ type: 'text', nullable: true })
  email!: string | null;

  /** citext, unique ignoring case (BR-ACC-03). Null until the user picks one. */
  @Column({ type: 'citext', nullable: true, unique: true })
  username!: string | null;

  @Column({ type: 'text' })
  displayName!: string;

  @Column({ type: 'timestamptz', nullable: true })
  usernameChangedAt!: Date | null;

  /** The name given up at the last change; reserved for 30 days (BR-ACC-05). */
  @Column({ type: 'citext', nullable: true })
  previousUsername!: string | null;

  @Column({ type: 'text', nullable: true })
  consentVersion!: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  consentAt!: Date | null;

  @Column({ type: 'text', unique: true })
  friendCode!: string;

  /** Storage key of the profile photo (avatars/{userId}/{uuid}.jpg); null = initials. */
  @Column({ type: 'text', nullable: true })
  avatarKey!: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  deletionRequestedAt!: Date | null;

  @Column({ type: 'text', default: 'active' })
  status!: UserStatus;
}
