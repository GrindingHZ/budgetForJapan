import { Injectable } from '@nestjs/common';
import { randomInt } from 'node:crypto';
import { EntityManager } from 'typeorm';
import { AppError } from '../../common/errors/app-error';
import { decodeTimeIdCursor, DEFAULT_PAGE_LIMIT, toPage } from '../../common/pagination/cursor';
import { Clock } from '../../common/time/clock';
import { MediaService } from '../media/media.service';
import { NotificationsService } from '../notifications/notifications.service';
import { User } from '../users/entities/user.entity';
import { isUniqueViolation } from '../users/users.service';
import { UserSummaryDto } from '../users/dto/me.dto';
import {
  GroupDto,
  GroupListDto,
  GroupSummaryDto,
  JoinRequestDto,
  JoinRequestPageDto,
  NoticeListDto,
} from './dto/groups.dto';
import { Group } from './entities/group.entity';
import { JoinRequest } from './entities/join-request.entity';
import {
  afterLeave,
  ApprovalProblem,
  approvalProblem,
  generateGroupCode,
  isJoinRequestExpired,
  joinRequestExpiresAt,
  MAX_GROUP_MEMBERS,
  MAX_GROUPS_PER_USER,
  normalizeGroupCode,
  normalizeGroupName,
  pickNextOwner,
  removalKind,
  removedNoticeText,
} from './groups.rules';
import { GroupsRepository, MyGroupRow } from './groups.repository';

export interface OwnershipHandOver {
  transferred: { groupId: string; newOwnerId: string }[];
  deleted: string[];
}

const CODE_ATTEMPTS = 8;

const APPROVAL_MESSAGES: Record<ApprovalProblem, string> = {
  REQUEST_EXPIRED: 'This join request has expired.',
  ALREADY_MEMBER: 'This person is already in the group.',
  GROUP_FULL: `This group already has ${MAX_GROUP_MEMBERS} members.`,
  GROUP_LIMIT_REACHED: `This person is already in ${MAX_GROUPS_PER_USER} groups.`,
};

/** Groups, members, codes and join requests (BR-GRP-01..05, spec 13.4). */
@Injectable()
export class GroupsService {
  constructor(
    private readonly repo: GroupsRepository,
    private readonly notifications: NotificationsService,
    private readonly clock: Clock,
    private readonly media: MediaService,
  ) {}

  // ---- exported checks for posts, leaderboard and insights ----

  isMember(groupId: string, userId: string): Promise<boolean> {
    return this.repo.isMember(groupId, userId);
  }

  memberGroupIds(userId: string): Promise<string[]> {
    return this.repo.memberGroupIds(userId);
  }

  /** Every member of any of the groups (post audience fan-out). */
  memberIds(groupIds: string[]): Promise<string[]> {
    return this.repo.memberIds(groupIds);
  }

  /** The caller's groups as {id, name}, oldest membership first. */
  async groupsOf(userId: string): Promise<{ id: string; name: string }[]> {
    return (await this.repo.listForUser(userId)).map((g) => ({ id: g.id, name: g.name }));
  }

  /** The group if the user is a member; otherwise 404 (TR-SEC-01, TC-LB-08). */
  async groupForMember(groupId: string, userId: string): Promise<Group> {
    const group = await this.repo.findGroup(groupId);
    if (!group || !(await this.repo.isMember(groupId, userId))) throw AppError.notFound('Group');
    return group;
  }

  // ---- groups ----

  /** POST /v1/groups (BR-GRP-01/02): the creator is owner and first member. */
  async create(caller: User, rawName: string): Promise<GroupDto> {
    const name = this.validName(rawName);
    const now = this.clock.now();
    for (let attempt = 0; ; attempt++) {
      try {
        const group = await this.repo.transaction(async (m) => {
          await this.repo.lockUser(caller.id, m);
          if ((await this.repo.countMemberships(caller.id, m)) >= MAX_GROUPS_PER_USER) {
            throw new AppError(
              'GROUP_LIMIT_REACHED',
              `You are already in ${MAX_GROUPS_PER_USER} groups.`,
            );
          }
          const code = await this.freeCode(m);
          const g = await this.repo.insertGroup(
            { name, ownerId: caller.id, code, codeCreatedAt: now, createdAt: now, updatedAt: now },
            m,
          );
          await this.repo.insertMember(g.id, caller.id, now, m);
          return g;
        });
        return this.get(caller.id, group.id);
      } catch (err) {
        // Two creators drew the same free code at once: try again with a new one.
        if (!isUniqueViolation(err) || attempt >= CODE_ATTEMPTS) throw err;
      }
    }
  }

  /** GET /v1/groups: the caller's groups (at most 5). */
  async listMine(userId: string): Promise<GroupListDto> {
    const rows = await this.repo.listForUser(userId);
    return { items: rows.map((r) => this.toSummary(r, userId)), nextCursor: null };
  }

  /** GET /v1/groups/{id}: members only, 404 otherwise. */
  async get(userId: string, groupId: string): Promise<GroupDto> {
    const group = await this.groupForMember(groupId, userId);
    const members = await this.repo.listMembersWithProfile(groupId);
    const me = members.find((m) => m.user_id === userId);
    const isOwner = group.ownerId === userId;
    return {
      id: group.id,
      name: group.name,
      code: group.code,
      ownerId: group.ownerId,
      isOwner,
      memberCount: members.length,
      joinedAt: (me?.joined_at ?? group.createdAt).toISOString(),
      maxMembers: MAX_GROUP_MEMBERS,
      codeCreatedAt: group.codeCreatedAt.toISOString(),
      members: await Promise.all(
        members.map(async (m) => ({
          user: await this.person(m),
          joinedAt: m.joined_at.toISOString(),
          isOwner: m.user_id === group.ownerId,
        })),
      ),
      pendingRequestCount: isOwner
        ? await this.repo.countPendingJoinRequests(groupId, this.clock.now())
        : null,
      createdAt: group.createdAt.toISOString(),
    };
  }

  /** PATCH /v1/groups/{id}: owner only (BR-GRP-04). */
  async rename(userId: string, groupId: string, rawName: string): Promise<GroupDto> {
    const name = this.validName(rawName);
    await this.ownedGroup(groupId, userId);
    await this.repo.updateGroup(groupId, { name });
    return this.get(userId, groupId);
  }

  /** POST /v1/groups/{id}/code: owner only; the old code stops working (BR-GRP-02, TC-GRP-08). */
  async newCode(userId: string, groupId: string): Promise<GroupDto> {
    await this.ownedGroup(groupId, userId);
    const now = this.clock.now();
    for (let attempt = 0; ; attempt++) {
      try {
        await this.repo.transaction(async (m) => {
          const code = await this.freeCode(m);
          await this.repo.updateGroup(groupId, { code, codeCreatedAt: now }, m);
        });
        return this.get(userId, groupId);
      } catch (err) {
        if (!isUniqueViolation(err) || attempt >= CODE_ATTEMPTS) throw err;
      }
    }
  }

  /**
   * DELETE /v1/groups/{id}/members/{userId}: leave (self) or remove (owner). The earliest member
   * takes over from a leaving owner; an empty group is deleted (BR-GRP-04). A removed member
   * gets a one-time notice (BR-GRP-05).
   */
  async removeMember(callerId: string, groupId: string, targetId: string): Promise<void> {
    await this.repo.transaction(async (m) => {
      const group = await this.repo.findGroupForUpdate(groupId, m);
      if (!group || !(await this.repo.isMember(groupId, callerId, m))) {
        throw AppError.notFound('Group');
      }
      const kind = removalKind(callerId, group.ownerId, targetId);
      if (kind === 'forbidden') {
        throw new AppError('FORBIDDEN', 'Only the group owner can remove members.');
      }
      const members = await this.repo.listMembers(groupId, m);
      if (!members.some((x) => x.userId === targetId)) throw AppError.notFound('Member');
      const next = afterLeave(members, targetId, group.ownerId);
      await this.repo.deleteMember(groupId, targetId, m);
      if (kind === 'remove') await this.repo.insertRemovedNotice(targetId, group.name, m);
      if (next.deleteGroup) await this.repo.deleteGroup(groupId, m);
      else if (next.newOwnerId) await this.repo.setOwner(groupId, next.newOwnerId, m);
    });
  }

  /** GET /v1/me/notices: "You were removed from <group>", each returned once (BR-GRP-05). */
  async takeNotices(userId: string): Promise<NoticeListDto> {
    const rows = await this.repo.takeRemovedNotices(userId);
    return {
      items: rows.map((n) => ({
        id: n.id,
        kind: 'removed_from_group' as const,
        groupName: n.groupName,
        message: removedNoticeText(n.groupName),
        createdAt: n.createdAt.toISOString(),
      })),
    };
  }

  // ---- join requests ----

  /** POST /v1/join-requests {code} (BR-GRP-03). Limits are checked when the owner approves. */
  async requestToJoin(caller: User, rawCode: string): Promise<JoinRequestDto> {
    const code = normalizeGroupCode(rawCode);
    const group = code ? await this.repo.findByCode(code) : null;
    if (!group) throw AppError.notFound('Group');
    const now = this.clock.now();
    const request = await this.repo.transaction(async (m) => {
      if (await this.repo.isMember(group.id, caller.id, m)) {
        throw new AppError('ALREADY_MEMBER', 'You are already in this group.');
      }
      const pending = await this.repo.findPendingJoin(group.id, caller.id, m);
      if (pending && !isJoinRequestExpired(pending.expiresAt, now)) {
        throw new AppError('REQUEST_EXISTS', 'You already asked to join this group.');
      }
      if (pending) await this.repo.setJoinStatus(pending.id, 'expired', now, m);
      return this.repo.insertJoinRequest(
        {
          groupId: group.id,
          userId: caller.id,
          status: 'pending',
          expiresAt: joinRequestExpiresAt(now),
          decidedAt: null,
          createdAt: now,
          updatedAt: now,
        },
        m,
      );
    });
    await this.notifications.notify('join_request', [group.ownerId], {
      requesterName: caller.displayName,
      groupName: group.name,
      groupId: group.id,
      requestId: request.id,
    });
    return this.toJoinDto(request, group, caller);
  }

  /** GET /v1/groups/{id}/join-requests: owner only. */
  async listJoinRequests(
    userId: string,
    groupId: string,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<JoinRequestPageDto> {
    const group = await this.ownedGroup(groupId, userId);
    const rows = await this.repo.listPendingJoinRequests(
      groupId,
      this.clock.now(),
      decodeTimeIdCursor(cursor),
      limit + 1,
    );
    const page = toPage(rows, limit, (r) => ({ t: r.cursor_ts, i: r.id }));
    return {
      items: await Promise.all(
        page.items.map(async (r) => ({
          id: r.id,
          groupId: r.group_id,
          groupName: group.name,
          user: await this.person(r),
          status: r.status,
          createdAt: r.created_at.toISOString(),
          expiresAt: r.expires_at.toISOString(),
        })),
      ),
      nextCursor: page.nextCursor,
    };
  }

  /** POST /v1/join-requests/{id}/approve (BR-GRP-03): GROUP_FULL, GROUP_LIMIT_REACHED, … */
  async approve(caller: User, requestId: string): Promise<JoinRequestDto> {
    const now = this.clock.now();
    const outcome = await this.repo.transaction(async (m) => {
      const { request, group } = await this.ownedRequest(caller.id, requestId, m);
      await this.repo.lockUser(request.userId, m);
      const problem = approvalProblem({
        expired: request.status === 'expired' || isJoinRequestExpired(request.expiresAt, now),
        alreadyMember: await this.repo.isMember(group.id, request.userId, m),
        memberCount: await this.repo.countMembers(group.id, m),
        requesterGroupCount: await this.repo.countMemberships(request.userId, m),
      });
      if (problem === 'REQUEST_EXPIRED') {
        if (request.status === 'pending') {
          await this.repo.setJoinStatus(request.id, 'expired', now, m);
        }
        return { problem, request, group };
      }
      if (problem) throw new AppError(problem, APPROVAL_MESSAGES[problem]);
      await this.repo.insertMember(group.id, request.userId, now, m);
      await this.repo.setJoinStatus(request.id, 'approved', now, m);
      return { problem: null, request: Object.assign(request, { status: 'approved' }), group };
    });
    if (outcome.problem) {
      throw new AppError(outcome.problem, APPROVAL_MESSAGES[outcome.problem]);
    }
    await this.notifications.notify('join_approved', [outcome.request.userId], {
      groupName: outcome.group.name,
      groupId: outcome.group.id,
    });
    return this.requestDto(outcome.request, outcome.group);
  }

  /** POST /v1/join-requests/{id}/decline: owner only. */
  async decline(caller: User, requestId: string): Promise<JoinRequestDto> {
    const now = this.clock.now();
    const { request, group } = await this.repo.transaction(async (m) => {
      const found = await this.ownedRequest(caller.id, requestId, m);
      await this.repo.setJoinStatus(found.request.id, 'declined', now, m);
      return {
        request: Object.assign(found.request, { status: 'declined', decidedAt: now }),
        group: found.group,
      };
    });
    return this.requestDto(request, group);
  }

  /**
   * BR-ACC-08: groups the user owned pass to the longest-standing member, or are deleted when
   * nobody else is in them. Runs in the caller's transaction.
   */
  async handOverOwnedGroups(userId: string, manager: EntityManager): Promise<OwnershipHandOver> {
    const result: OwnershipHandOver = { transferred: [], deleted: [] };
    for (const group of await this.repo.listOwnedForUpdate(userId, manager)) {
      const members = await this.repo.listMembers(group.id, manager);
      const next = pickNextOwner(members, userId);
      if (next) {
        await this.repo.setOwner(group.id, next, manager);
        result.transferred.push({ groupId: group.id, newOwnerId: next });
      } else {
        await this.repo.deleteGroup(group.id, manager);
        result.deleted.push(group.id);
      }
    }
    return result;
  }

  // ---- helpers ----

  private validName(raw: string): string {
    const name = normalizeGroupName(raw);
    if (!name) throw AppError.validation('Group names are 1–40 characters.', { field: 'name' });
    return name;
  }

  /** Members who are not the owner get 403; everyone else 404 (TC-GRP-06, TR-SEC-01). */
  private async ownedGroup(groupId: string, userId: string): Promise<Group> {
    const group = await this.groupForMember(groupId, userId);
    if (group.ownerId !== userId) {
      throw new AppError('FORBIDDEN', 'Only the group owner can do this.');
    }
    return group;
  }

  private async ownedRequest(
    callerId: string,
    requestId: string,
    m: EntityManager,
  ): Promise<{ request: JoinRequest; group: Group }> {
    const request = await this.repo.findJoinRequestForUpdate(requestId, m);
    const group = request ? await this.repo.findGroupForUpdate(request.groupId, m) : null;
    if (!request || !group) throw AppError.notFound('Join request');
    if (group.ownerId !== callerId) {
      if (await this.repo.isMember(group.id, callerId, m)) {
        throw new AppError('FORBIDDEN', 'Only the group owner can do this.');
      }
      throw AppError.notFound('Join request');
    }
    if (request.status !== 'pending' && request.status !== 'expired') {
      throw AppError.notFound('Join request');
    }
    return { request, group };
  }

  private async freeCode(m: EntityManager): Promise<string> {
    for (let i = 0; i < CODE_ATTEMPTS; i++) {
      const code = generateGroupCode((n) => randomInt(n));
      if (!(await this.repo.codeExists(code, m))) return code;
    }
    throw new Error('Could not find a free group code');
  }

  private toSummary(r: MyGroupRow, userId: string): GroupSummaryDto {
    return {
      id: r.id,
      name: r.name,
      code: r.code,
      ownerId: r.owner_id,
      isOwner: r.owner_id === userId,
      memberCount: Number(r.member_count),
      joinedAt: r.joined_at.toISOString(),
    };
  }

  /** A member or requester row as a user summary (photo link only when there is a photo). */
  private async person(r: {
    user_id: string;
    username: string | null;
    display_name: string;
    avatar_key: string | null;
  }): Promise<UserSummaryDto> {
    return {
      id: r.user_id,
      username: r.username ?? '',
      displayName: r.display_name,
      avatarUrl: await this.media.avatarUrl(r.avatar_key),
    };
  }

  private async toJoinDto(r: JoinRequest, group: Group, requester: User): Promise<JoinRequestDto> {
    return {
      id: r.id,
      groupId: group.id,
      groupName: group.name,
      user: {
        id: requester.id,
        username: requester.username ?? '',
        displayName: requester.displayName,
        avatarUrl: await this.media.avatarUrl(requester.avatarKey),
      },
      status: r.status,
      createdAt: r.createdAt.toISOString(),
      expiresAt: r.expiresAt.toISOString(),
    };
  }

  private async requestDto(r: JoinRequest, group: Group): Promise<JoinRequestDto> {
    const p = await this.repo.findProfile(r.userId);
    return {
      id: r.id,
      groupId: group.id,
      groupName: group.name,
      user: {
        id: r.userId,
        username: p?.username ?? '',
        displayName: p?.display_name ?? '',
        avatarUrl: await this.media.avatarUrl(p?.avatar_key),
      },
      status: r.status,
      createdAt: r.createdAt.toISOString(),
      expiresAt: r.expiresAt.toISOString(),
    };
  }
}
