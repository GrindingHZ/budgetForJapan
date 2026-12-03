import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { sqlIsoMicros } from '../../common/pagination/cursor';
import { returningRows } from '../../database/raw-result';
import { GroupMember } from './entities/group-member.entity';
import { Group } from './entities/group.entity';
import { JoinRequest, JoinRequestStatus } from './entities/join-request.entity';
import { RemovedNotice } from './entities/removed-notice.entity';

export interface MyGroupRow {
  id: string;
  name: string;
  code: string;
  owner_id: string;
  member_count: string;
  joined_at: Date;
}

export interface MemberRow {
  user_id: string;
  username: string | null;
  display_name: string;
  avatar_key: string | null;
  joined_at: Date;
}

export interface JoinRequestRow {
  id: string;
  group_id: string;
  status: JoinRequestStatus;
  created_at: Date;
  expires_at: Date;
  cursor_ts: string;
  user_id: string;
  username: string | null;
  display_name: string;
  avatar_key: string | null;
}

@Injectable()
export class GroupsRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  transaction<T>(fn: (manager: EntityManager) => Promise<T>): Promise<T> {
    return this.dataSource.transaction(fn);
  }

  /** Serialises group-count checks of one user (create, approve) inside a transaction. */
  async lockUser(userId: string, manager: EntityManager): Promise<void> {
    await manager.query(`SELECT 1 FROM users WHERE id = $1 FOR UPDATE`, [userId]);
  }

  listOwnedForUpdate(ownerId: string, manager: EntityManager): Promise<Group[]> {
    return manager.find(Group, { where: { ownerId }, lock: { mode: 'pessimistic_write' } });
  }

  listMembers(groupId: string, manager?: EntityManager): Promise<GroupMember[]> {
    return this.m(manager).find(GroupMember, { where: { groupId } });
  }

  async setOwner(groupId: string, ownerId: string, manager: EntityManager): Promise<void> {
    await manager.update(Group, { id: groupId }, { ownerId });
  }

  async deleteGroup(groupId: string, manager: EntityManager): Promise<void> {
    await manager.delete(Group, { id: groupId });
  }

  findGroup(id: string, manager?: EntityManager): Promise<Group | null> {
    return this.m(manager).findOne(Group, { where: { id } });
  }

  findGroupForUpdate(id: string, manager: EntityManager): Promise<Group | null> {
    return manager.findOne(Group, { where: { id }, lock: { mode: 'pessimistic_write' } });
  }

  findByCode(code: string): Promise<Group | null> {
    return this.m().findOne(Group, { where: { code } });
  }

  async codeExists(code: string, manager?: EntityManager): Promise<boolean> {
    return (await this.m(manager).count(Group, { where: { code } })) > 0;
  }

  insertGroup(values: Partial<Group>, manager: EntityManager): Promise<Group> {
    return manager.save(Group, manager.create(Group, values));
  }

  async updateGroup(id: string, values: Partial<Group>, manager?: EntityManager): Promise<void> {
    await this.m(manager).update(Group, { id }, values);
  }

  async insertMember(
    groupId: string,
    userId: string,
    joinedAt: Date,
    manager: EntityManager,
  ): Promise<void> {
    await manager.insert(GroupMember, { groupId, userId, joinedAt });
  }

  async deleteMember(groupId: string, userId: string, manager: EntityManager): Promise<number> {
    const r = await manager.delete(GroupMember, { groupId, userId });
    return r.affected ?? 0;
  }

  async isMember(groupId: string, userId: string, manager?: EntityManager): Promise<boolean> {
    return (await this.m(manager).count(GroupMember, { where: { groupId, userId } })) > 0;
  }

  findMembership(groupId: string, userId: string): Promise<GroupMember | null> {
    return this.m().findOne(GroupMember, { where: { groupId, userId } });
  }

  async countMemberships(userId: string, manager?: EntityManager): Promise<number> {
    return this.m(manager).count(GroupMember, { where: { userId } });
  }

  async countMembers(groupId: string, manager?: EntityManager): Promise<number> {
    return this.m(manager).count(GroupMember, { where: { groupId } });
  }

  async memberGroupIds(userId: string): Promise<string[]> {
    const rows = await this.m().find(GroupMember, { where: { userId }, select: ['groupId'] });
    return rows.map((r) => r.groupId);
  }

  async memberIds(groupIds: string[]): Promise<string[]> {
    if (groupIds.length === 0) return [];
    const rows: { user_id: string }[] = await this.m().query(
      `SELECT DISTINCT user_id FROM group_members WHERE group_id = ANY($1::uuid[])`,
      [groupIds],
    );
    return rows.map((r) => r.user_id);
  }

  /** The caller's groups with member counts, oldest membership first. */
  listForUser(userId: string): Promise<MyGroupRow[]> {
    return this.m().query(
      `SELECT g.id, g.name, g.code, g.owner_id, me.joined_at,
              (SELECT count(*) FROM group_members gm JOIN users u ON u.id = gm.user_id
                WHERE gm.group_id = g.id AND u.status = 'active') AS member_count
         FROM group_members me JOIN groups g ON g.id = me.group_id
        WHERE me.user_id = $1
        ORDER BY me.joined_at ASC, g.id ASC`,
      [userId],
    );
  }

  /** Members with their public profile (users being deleted are left out). */
  listMembersWithProfile(groupId: string): Promise<MemberRow[]> {
    return this.m().query(
      `SELECT u.id AS user_id, u.username, u.display_name, u.avatar_key, gm.joined_at
         FROM group_members gm JOIN users u ON u.id = gm.user_id
        WHERE gm.group_id = $1 AND u.status = 'active'
        ORDER BY gm.joined_at ASC, u.id ASC`,
      [groupId],
    );
  }

  /** Public profile of one user (join request rows of non-members). */
  async findProfile(userId: string): Promise<MemberRow | null> {
    const rows: MemberRow[] = await this.m().query(
      `SELECT id AS user_id, username, display_name, avatar_key, created_at AS joined_at
         FROM users WHERE id = $1`,
      [userId],
    );
    return rows[0] ?? null;
  }

  // ---- join requests ----

  findPendingJoin(groupId: string, userId: string, manager?: EntityManager) {
    return this.m(manager).findOne(JoinRequest, {
      where: { groupId, userId, status: 'pending' },
    });
  }

  findJoinRequestForUpdate(id: string, manager: EntityManager): Promise<JoinRequest | null> {
    return manager.findOne(JoinRequest, { where: { id }, lock: { mode: 'pessimistic_write' } });
  }

  insertJoinRequest(values: Partial<JoinRequest>, manager: EntityManager): Promise<JoinRequest> {
    return manager.save(JoinRequest, manager.create(JoinRequest, values));
  }

  async setJoinStatus(
    id: string,
    status: JoinRequestStatus,
    decidedAt: Date,
    manager?: EntityManager,
  ): Promise<void> {
    await this.m(manager).update(JoinRequest, { id }, { status, decidedAt });
  }

  /** Live pending requests of a group, oldest first (the owner works through them). */
  listPendingJoinRequests(
    groupId: string,
    now: Date,
    cursor: { t: string; i: string } | null,
    limit: number,
  ): Promise<JoinRequestRow[]> {
    return this.m().query(
      `SELECT r.id, r.group_id, r.status, r.created_at, r.expires_at,
              ${sqlIsoMicros('r.created_at')} AS cursor_ts,
              u.id AS user_id, u.username, u.display_name, u.avatar_key
         FROM join_requests r JOIN users u ON u.id = r.user_id
        WHERE r.group_id = $1 AND r.status = 'pending' AND r.expires_at > $2
          AND u.status = 'active'
          AND ($3::timestamptz IS NULL OR (r.created_at, r.id) > ($3::timestamptz, $4::uuid))
        ORDER BY r.created_at ASC, r.id ASC
        LIMIT $5`,
      [groupId, now, cursor?.t ?? null, cursor?.i ?? null, limit],
    );
  }

  async countPendingJoinRequests(groupId: string, now: Date): Promise<number> {
    const rows: { n: string }[] = await this.m().query(
      `SELECT count(*) AS n FROM join_requests
        WHERE group_id = $1 AND status = 'pending' AND expires_at > $2`,
      [groupId, now],
    );
    return Number(rows[0]?.n ?? 0);
  }

  // ---- removed notices (BR-GRP-05) ----

  async insertRemovedNotice(userId: string, groupName: string, manager: EntityManager) {
    await manager.insert(RemovedNotice, { userId, groupName });
  }

  /** Returns and deletes the user's notices, so each is shown once. */
  async takeRemovedNotices(userId: string): Promise<RemovedNotice[]> {
    const rows = returningRows<{
      id: string;
      user_id: string;
      group_name: string;
      created_at: Date;
    }>(
      await this.m().query(
        `DELETE FROM removed_notices WHERE user_id = $1
          RETURNING id, user_id, group_name, created_at`,
        [userId],
      ),
    );
    return rows
      .map((r) =>
        Object.assign(new RemovedNotice(), {
          id: r.id,
          userId: r.user_id,
          groupName: r.group_name,
          createdAt: r.created_at,
        }),
      )
      .sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime());
  }
}
