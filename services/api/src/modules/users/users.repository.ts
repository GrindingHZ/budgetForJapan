import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { NotificationSetting } from './entities/notification-setting.entity';
import { User } from './entities/user.entity';
import { USERNAME_CHANGE_DAYS } from './users.rules';

@Injectable()
export class UsersRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  transaction<T>(fn: (manager: EntityManager) => Promise<T>): Promise<T> {
    return this.dataSource.transaction(fn);
  }

  findById(id: string, manager?: EntityManager): Promise<User | null> {
    return this.m(manager).findOne(User, { where: { id } });
  }

  findByClerkId(clerkUserId: string, manager?: EntityManager): Promise<User | null> {
    return this.m(manager).findOne(User, { where: { clerkUserId } });
  }

  /** citext column: equality ignores case. */
  findByUsername(username: string, manager?: EntityManager): Promise<User | null> {
    return this.m(manager)
      .createQueryBuilder(User, 'u')
      .where('u.username = :username', { username })
      .getOne();
  }

  /**
   * Taken = someone's current username, or someone else's username given up less than 30 days
   * ago (BR-ACC-05). The caller's own previous name is free for them.
   */
  async isUsernameTaken(
    username: string,
    exceptUserId: string | null,
    now: Date,
  ): Promise<boolean> {
    const rows: unknown[] = await this.m().query(
      `SELECT 1 FROM users
        WHERE (username = $1::citext AND ($2::uuid IS NULL OR id <> $2::uuid))
           OR (previous_username = $1::citext AND ($2::uuid IS NULL OR id <> $2::uuid)
               AND username_changed_at > $3::timestamptz - make_interval(days => $4))
        LIMIT 1`,
      [username, exceptUserId, now, USERNAME_CHANGE_DAYS],
    );
    return rows.length > 0;
  }

  /** Inserts unless the Clerk id exists; returns the stored row either way. */
  async insertIfMissing(values: Partial<User>, manager?: EntityManager): Promise<User> {
    const m = this.m(manager);
    await m.createQueryBuilder().insert().into(User).values(values).orIgnore().execute();
    const row = await m.findOne(User, { where: { clerkUserId: values.clerkUserId } });
    if (!row) throw new Error('User insert failed');
    return row;
  }

  async update(id: string, values: Partial<User>, manager?: EntityManager): Promise<void> {
    await this.m(manager).update(User, { id }, values);
  }

  /**
   * BR-FRD-01/04: exact username match ignoring case; users who blocked the caller and users
   * being deleted are not found.
   */
  searchByUsername(username: string, callerId: string): Promise<User | null> {
    return this.m()
      .createQueryBuilder(User, 'u')
      .where('u.username = :username', { username })
      .andWhere(`u.status = 'active'`)
      .andWhere(
        `NOT EXISTS (SELECT 1 FROM blocks b WHERE b.blocker_id = u.id AND b.blocked_id = :callerId)`,
        { callerId },
      )
      .getOne();
  }

  /** Active users only (friend requests by username or QR, BR-FRD-01). */
  findActiveBy(where: { username?: string; friendCode?: string }): Promise<User | null> {
    const qb = this.m().createQueryBuilder(User, 'u').where(`u.status = 'active'`);
    if (where.username !== undefined) qb.andWhere('u.username = :username', where);
    if (where.friendCode !== undefined) qb.andWhere('u.friendCode = :friendCode', where);
    return qb.getOne();
  }

  listActiveWithUsername(limit: number): Promise<User[]> {
    return this.m()
      .createQueryBuilder(User, 'u')
      .where(`u.status = 'active' AND u.username IS NOT NULL`)
      .orderBy('u.username', 'ASC')
      .limit(limit)
      .getMany();
  }

  listDeleting(limit: number): Promise<User[]> {
    return this.m().find(User, {
      where: { status: 'deleting' },
      order: { deletionRequestedAt: 'ASC' },
      take: limit,
    });
  }

  async deleteUser(id: string, manager: EntityManager): Promise<void> {
    await manager.delete(User, { id });
  }

  listNotificationSettings(userId: string): Promise<NotificationSetting[]> {
    return this.m().find(NotificationSetting, { where: { userId } });
  }

  async upsertNotificationSettings(rows: Partial<NotificationSetting>[]): Promise<void> {
    if (rows.length === 0) return;
    await this.m()
      .createQueryBuilder()
      .insert()
      .into(NotificationSetting)
      .values(rows)
      .orUpdate(['enabled', 'updated_at'], ['user_id', 'event'])
      .execute();
  }
}
