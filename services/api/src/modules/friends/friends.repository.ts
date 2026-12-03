import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { sqlIsoMicros } from '../../common/pagination/cursor';
import { returningCount } from '../../database/raw-result';
import { Block } from './entities/block.entity';
import { FriendRequest, FriendRequestStatus } from './entities/friend-request.entity';
import { Friendship } from './entities/friendship.entity';
import { orderedPair } from './friends.rules';

/** The other person of a listed row, plus the keyset cursor value. */
export interface PersonRow {
  user_id: string;
  username: string | null;
  display_name: string;
  avatar_key: string | null;
}

export interface RequestRow extends PersonRow {
  id: string;
  status: FriendRequestStatus;
  created_at: Date;
  cursor_ts: string;
}

export interface FriendRow extends PersonRow {
  since: Date;
}

export interface BlockRow extends PersonRow {
  blocked_at: Date;
  cursor_ts: string;
}

@Injectable()
export class FriendsRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  transaction<T>(fn: (m: EntityManager) => Promise<T>): Promise<T> {
    return this.dataSource.transaction(fn);
  }

  findRequestForUpdate(id: string, m: EntityManager): Promise<FriendRequest | null> {
    return m.findOne(FriendRequest, { where: { id }, lock: { mode: 'pessimistic_write' } });
  }

  findPending(fromUserId: string, toUserId: string, m?: EntityManager) {
    return this.m(m).findOne(FriendRequest, {
      where: { fromUserId, toUserId, status: 'pending' },
    });
  }

  /** decided_at of the latest declined request from → to (BR-FRD-02 resend wait). */
  async lastDeclinedAt(fromUserId: string, toUserId: string, m?: EntityManager) {
    const rows: { decided_at: Date | null }[] = await this.m(m).query(
      `SELECT max(decided_at) AS decided_at FROM friend_requests
        WHERE from_user_id = $1 AND to_user_id = $2 AND status = 'declined'`,
      [fromUserId, toUserId],
    );
    return rows[0]?.decided_at ?? null;
  }

  insertRequest(fromUserId: string, toUserId: string, now: Date, m: EntityManager) {
    return m.save(
      FriendRequest,
      m.create(FriendRequest, {
        fromUserId,
        toUserId,
        status: 'pending',
        decidedAt: null,
        createdAt: now,
        updatedAt: now,
      }),
    );
  }

  async setStatus(
    id: string,
    status: FriendRequestStatus,
    decidedAt: Date,
    m?: EntityManager,
  ): Promise<void> {
    await this.m(m).update(FriendRequest, { id }, { status, decidedAt });
  }

  /** Pending requests in either direction become cancelled (block, BR-FRD-04). */
  async cancelPendingBetween(x: string, y: string, now: Date, m: EntityManager): Promise<number> {
    const raw: unknown = await m.query(
      `UPDATE friend_requests SET status = 'cancelled', decided_at = $3, updated_at = now()
        WHERE status = 'pending'
          AND ((from_user_id = $1 AND to_user_id = $2) OR (from_user_id = $2 AND to_user_id = $1))
        RETURNING id`,
      [x, y, now],
    );
    return returningCount(raw);
  }

  async areFriends(x: string, y: string, m?: EntityManager): Promise<boolean> {
    const [a, b] = orderedPair(x, y);
    return (await this.m(m).count(Friendship, { where: { userAId: a, userBId: b } })) > 0;
  }

  async countFriends(userId: string, m?: EntityManager): Promise<number> {
    const rows: { n: string }[] = await this.m(m).query(
      `SELECT count(*) AS n FROM friendships WHERE user_a_id = $1 OR user_b_id = $1`,
      [userId],
    );
    return Number(rows[0]?.n ?? 0);
  }

  async insertFriendship(x: string, y: string, now: Date, m: EntityManager): Promise<void> {
    const [a, b] = orderedPair(x, y);
    await m
      .createQueryBuilder()
      .insert()
      .into(Friendship)
      .values({ userAId: a, userBId: b, createdAt: now, updatedAt: now })
      .orIgnore()
      .execute();
  }

  async deleteFriendship(x: string, y: string, m?: EntityManager): Promise<number> {
    const [a, b] = orderedPair(x, y);
    const r = await this.m(m).delete(Friendship, { userAId: a, userBId: b });
    return r.affected ?? 0;
  }

  async friendIds(userId: string): Promise<string[]> {
    const rows: { id: string }[] = await this.m().query(
      `SELECT CASE WHEN user_a_id = $1 THEN user_b_id ELSE user_a_id END AS id
         FROM friendships WHERE user_a_id = $1 OR user_b_id = $1`,
      [userId],
    );
    return rows.map((r) => r.id);
  }

  /** {callerBlockedTarget, targetBlockedCaller} in one query. */
  async blockState(callerId: string, targetId: string, m?: EntityManager) {
    const rows: { blocker_id: string }[] = await this.m(m).query(
      `SELECT blocker_id FROM blocks
        WHERE (blocker_id = $1 AND blocked_id = $2) OR (blocker_id = $2 AND blocked_id = $1)`,
      [callerId, targetId],
    );
    return {
      callerBlockedTarget: rows.some((r) => r.blocker_id === callerId),
      targetBlockedCaller: rows.some((r) => r.blocker_id === targetId),
    };
  }

  async blockedEitherWayIds(userId: string): Promise<string[]> {
    const rows: { id: string }[] = await this.m().query(
      `SELECT blocked_id AS id FROM blocks WHERE blocker_id = $1
       UNION SELECT blocker_id AS id FROM blocks WHERE blocked_id = $1`,
      [userId],
    );
    return rows.map((r) => r.id);
  }

  async insertBlock(blockerId: string, blockedId: string, now: Date, m: EntityManager) {
    await m
      .createQueryBuilder()
      .insert()
      .into(Block)
      .values({ blockerId, blockedId, createdAt: now, updatedAt: now })
      .orIgnore()
      .execute();
  }

  async deleteBlock(blockerId: string, blockedId: string): Promise<number> {
    const r = await this.m().delete(Block, { blockerId, blockedId });
    return r.affected ?? 0;
  }

  findBlock(blockerId: string, blockedId: string, m?: EntityManager): Promise<Block | null> {
    return this.m(m).findOne(Block, { where: { blockerId, blockedId } });
  }

  /**
   * Live pending requests of a user, newest first, with the other person. Requests older than
   * the 30-day expiry are not listed even before cleanup-daily marks them (BR-FRD-02).
   */
  listPending(
    userId: string,
    direction: 'in' | 'out',
    createdAfter: Date,
    cursor: { t: string; i: string } | null,
    limit: number,
  ): Promise<RequestRow[]> {
    const mine = direction === 'in' ? 'to_user_id' : 'from_user_id';
    const other = direction === 'in' ? 'from_user_id' : 'to_user_id';
    return this.m().query(
      `SELECT r.id, r.status, r.created_at, ${sqlIsoMicros('r.created_at')} AS cursor_ts,
              u.id AS user_id, u.username, u.display_name, u.avatar_key
         FROM friend_requests r JOIN users u ON u.id = r.${other}
        WHERE r.${mine} = $1 AND r.status = 'pending' AND r.created_at > $2
          AND u.status = 'active'
          AND ($3::timestamptz IS NULL OR (r.created_at, r.id) < ($3::timestamptz, $4::uuid))
        ORDER BY r.created_at DESC, r.id DESC
        LIMIT $5`,
      [userId, createdAfter, cursor?.t ?? null, cursor?.i ?? null, limit],
    );
  }

  /** Friends ordered by display name, then id (keyset on both). */
  listFriends(
    userId: string,
    cursor: { n: string; i: string } | null,
    limit: number,
  ): Promise<FriendRow[]> {
    return this.m().query(
      `SELECT u.id AS user_id, u.username, u.display_name, u.avatar_key, f.created_at AS since
         FROM friendships f
         JOIN users u ON u.id = CASE WHEN f.user_a_id = $1 THEN f.user_b_id ELSE f.user_a_id END
        WHERE (f.user_a_id = $1 OR f.user_b_id = $1) AND u.status = 'active'
          AND ($2::text IS NULL OR (u.display_name, u.id) > ($2::text, $3::uuid))
        ORDER BY u.display_name ASC, u.id ASC
        LIMIT $4`,
      [userId, cursor?.n ?? null, cursor?.i ?? null, limit],
    );
  }

  listBlocks(
    blockerId: string,
    cursor: { t: string; i: string } | null,
    limit: number,
  ): Promise<BlockRow[]> {
    return this.m().query(
      `SELECT u.id AS user_id, u.username, u.display_name, u.avatar_key, b.created_at AS blocked_at,
              ${sqlIsoMicros('b.created_at')} AS cursor_ts
         FROM blocks b JOIN users u ON u.id = b.blocked_id
        WHERE b.blocker_id = $1
          AND ($2::timestamptz IS NULL OR (b.created_at, b.blocked_id) < ($2::timestamptz, $3::uuid))
        ORDER BY b.created_at DESC, b.blocked_id DESC
        LIMIT $4`,
      [blockerId, cursor?.t ?? null, cursor?.i ?? null, limit],
    );
  }
}
