import { Injectable } from '@nestjs/common';
import { EntityManager } from 'typeorm';
import { AppError } from '../../common/errors/app-error';
import {
  decodeCursor,
  decodeTimeIdCursor,
  DEFAULT_PAGE_LIMIT,
  toPage,
} from '../../common/pagination/cursor';
import { Clock } from '../../common/time/clock';
import { addDays } from '../../common/time/time.rules';
import { MediaService } from '../media/media.service';
import { NotificationsService } from '../notifications/notifications.service';
import { UserSummaryDto } from '../users/dto/me.dto';
import { User } from '../users/entities/user.entity';
import { isUniqueViolation, UsersService } from '../users/users.service';
import {
  BlockDto,
  BlockPageDto,
  CreateFriendRequestDto,
  FriendPageDto,
  FriendRequestDto,
  FriendRequestPageDto,
  RequestDirection,
} from './dto/friends.dto';
import { FriendRequest } from './entities/friend-request.entity';
import { FriendsRepository, PersonRow } from './friends.repository';
import {
  decideSendRequest,
  FRIEND_REQUEST_EXPIRY_DAYS,
  friendLimitProblem,
  isRequestExpired,
  requestExpiresAt,
} from './friends.rules';

/** Friend requests, friendships and blocks (BR-FRD-01..04). */
@Injectable()
export class FriendsService {
  constructor(
    private readonly repo: FriendsRepository,
    private readonly users: UsersService,
    private readonly notifications: NotificationsService,
    private readonly clock: Clock,
    private readonly media: MediaService,
  ) {}

  private async summaryOf(row: PersonRow): Promise<UserSummaryDto> {
    return {
      id: row.user_id,
      username: row.username ?? '',
      displayName: row.display_name,
      avatarUrl: await this.media.avatarUrl(row.avatar_key),
    };
  }

  // ---- exported checks used by posts, feed and other modules ----

  areFriends(x: string, y: string): Promise<boolean> {
    return this.repo.areFriends(x, y);
  }

  /** BR-FRD-04: true when either user blocked the other. */
  async isBlockedEitherWay(x: string, y: string): Promise<boolean> {
    const s = await this.repo.blockState(x, y);
    return s.callerBlockedTarget || s.targetBlockedCaller;
  }

  friendIds(userId: string): Promise<string[]> {
    return this.repo.friendIds(userId);
  }

  blockedEitherWayIds(userId: string): Promise<string[]> {
    return this.repo.blockedEitherWayIds(userId);
  }

  // ---- requests ----

  /** POST /v1/friend-requests (BR-FRD-01/02/03/04). */
  async sendRequest(caller: User, dto: CreateFriendRequestDto): Promise<FriendRequestDto> {
    const hasName = dto.username !== undefined;
    const hasCode = dto.friendCode !== undefined;
    if (hasName === hasCode) {
      throw AppError.validation('Send either username or friendCode.', {
        fields: ['username', 'friendCode'],
      });
    }
    const target = await this.users.findActiveForFriendRequest(dto);
    if (!target) throw AppError.notFound('User');
    const now = this.clock.now();

    const outcome = await this.repo.transaction(async (m) => {
      const block = await this.repo.blockState(caller.id, target.id, m);
      const outgoing = await this.livePending(caller.id, target.id, now, m);
      const incoming = await this.livePending(target.id, caller.id, now, m);
      const decision = decideSendRequest({
        isSelf: caller.id === target.id,
        blockedByTarget: block.targetBlockedCaller,
        callerBlockedTarget: block.callerBlockedTarget,
        alreadyFriends: await this.repo.areFriends(caller.id, target.id, m),
        outgoingPending: outgoing !== null,
        incomingPending: incoming !== null,
        lastDeclinedAt: await this.repo.lastDeclinedAt(caller.id, target.id, m),
        callerFriendCount: await this.repo.countFriends(caller.id, m),
        targetFriendCount: await this.repo.countFriends(target.id, m),
        now,
      });
      if (decision.kind === 'refuse') {
        throw new AppError(decision.code, decision.message, decision.details ?? {});
      }
      if (decision.kind === 'accept_incoming' && incoming) {
        // BR-FRD-02: both sent a request, so they are friends at once.
        await this.repo.setStatus(incoming.id, 'accepted', now, m);
        await this.repo.insertFriendship(caller.id, target.id, now, m);
        return { request: { ...incoming, status: 'accepted' as const }, mutual: true };
      }
      try {
        const request = await this.repo.insertRequest(caller.id, target.id, now, m);
        return { request, mutual: false };
      } catch (err) {
        if (isUniqueViolation(err)) {
          throw new AppError('REQUEST_EXISTS', 'You already sent a request.');
        }
        throw err;
      }
    });

    if (outcome.mutual) {
      await this.notifications.notify('friend_request_accepted', [target.id], {
        byName: caller.displayName,
        userId: caller.id,
      });
      return this.toRequestDto(outcome.request, 'in', await this.users.toSummary(target));
    }
    await this.notifications.notify('friend_request_received', [target.id], {
      fromName: caller.displayName,
      requestId: outcome.request.id,
    });
    return this.toRequestDto(outcome.request, 'out', await this.users.toSummary(target));
  }

  /** GET /v1/friend-requests?direction=in|out: live pending requests, newest first. */
  async listRequests(
    userId: string,
    direction: RequestDirection,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<FriendRequestPageDto> {
    const after = addDays(this.clock.now(), -FRIEND_REQUEST_EXPIRY_DAYS);
    const rows = await this.repo.listPending(
      userId,
      direction,
      after,
      decodeTimeIdCursor(cursor),
      limit + 1,
    );
    const page = toPage(rows, limit, (r) => ({ t: r.cursor_ts, i: r.id }));
    return {
      items: await Promise.all(
        page.items.map(async (r) => ({
          id: r.id,
          direction,
          user: await this.summaryOf(r),
          status: r.status,
          createdAt: r.created_at.toISOString(),
          expiresAt: requestExpiresAt(r.created_at).toISOString(),
        })),
      ),
      nextCursor: page.nextCursor,
    };
  }

  /** POST /v1/friend-requests/{id}/accept: receiver only (others get 404). */
  async accept(caller: User, requestId: string): Promise<FriendRequestDto> {
    const now = this.clock.now();
    const request = await this.decide(caller.id, requestId, now, async (r, m) => {
      const limit = friendLimitProblem(
        await this.repo.countFriends(caller.id, m),
        await this.repo.countFriends(r.fromUserId, m),
      );
      if (limit && limit.kind === 'refuse') {
        throw new AppError(limit.code, limit.message, limit.details ?? {});
      }
      await this.repo.setStatus(r.id, 'accepted', now, m);
      await this.repo.insertFriendship(r.fromUserId, r.toUserId, now, m);
      return Object.assign(r, { status: 'accepted' as const, decidedAt: now });
    });
    await this.notifications.notify('friend_request_accepted', [request.fromUserId], {
      byName: caller.displayName,
      userId: caller.id,
    });
    return this.toRequestDto(request, 'in', await this.summaryById(request.fromUserId));
  }

  /** POST /v1/friend-requests/{id}/decline: receiver only. No notice to the sender. */
  async decline(caller: User, requestId: string): Promise<FriendRequestDto> {
    const now = this.clock.now();
    const request = await this.decide(caller.id, requestId, now, async (r, m) => {
      await this.repo.setStatus(r.id, 'declined', now, m);
      return Object.assign(r, { status: 'declined' as const, decidedAt: now });
    });
    return this.toRequestDto(request, 'in', await this.summaryById(request.fromUserId));
  }

  /** DELETE /v1/friend-requests/{id}: the sender cancels a pending request. */
  async cancel(caller: User, requestId: string): Promise<void> {
    const now = this.clock.now();
    await this.repo.transaction(async (m) => {
      const r = await this.repo.findRequestForUpdate(requestId, m);
      if (!r || r.fromUserId !== caller.id || r.status !== 'pending') {
        throw AppError.notFound('Friend request');
      }
      await this.repo.setStatus(r.id, 'cancelled', now, m);
    });
  }

  // ---- friends ----

  async listFriends(
    userId: string,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<FriendPageDto> {
    let c: { n: string; i: string } | null = null;
    if (cursor !== undefined) {
      const raw = decodeCursor<{ n?: unknown; i?: unknown }>(cursor);
      if (typeof raw.n !== 'string' || typeof raw.i !== 'string' || !UUID.test(raw.i)) {
        throw AppError.validation('The cursor is not valid.', { field: 'cursor' });
      }
      c = { n: raw.n, i: raw.i };
    }
    const rows = await this.repo.listFriends(userId, c, limit + 1);
    const page = toPage(rows, limit, (r) => ({ n: r.display_name, i: r.user_id }));
    return {
      items: await Promise.all(
        page.items.map(async (r) => ({
          user: await this.summaryOf(r),
          since: r.since.toISOString(),
        })),
      ),
      nextCursor: page.nextCursor,
    };
  }

  /** DELETE /v1/friends/{userId}: either side, no notice (BR-FRD-03). Idempotent. */
  async removeFriend(userId: string, otherId: string): Promise<void> {
    await this.repo.deleteFriendship(userId, otherId);
  }

  // ---- blocks ----

  /**
   * POST /v1/blocks (BR-FRD-04): removes the friendship and pending requests both ways. Shared
   * groups stay; posts and reactions between them are hidden by the feed queries.
   */
  async block(caller: User, targetId: string): Promise<BlockDto> {
    if (targetId === caller.id) throw AppError.validation('You cannot block yourself.');
    const target = await this.users.findById(targetId);
    if (!target || target.status !== 'active') throw AppError.notFound('User');
    const now = this.clock.now();
    const blockedAt = await this.repo.transaction(async (m) => {
      await this.repo.insertBlock(caller.id, target.id, now, m);
      await this.repo.deleteFriendship(caller.id, target.id, m);
      await this.repo.cancelPendingBetween(caller.id, target.id, now, m);
      return (await this.repo.findBlock(caller.id, target.id, m))?.createdAt ?? now;
    });
    return { user: await this.users.toSummary(target), blockedAt: blockedAt.toISOString() };
  }

  async listBlocks(
    userId: string,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<BlockPageDto> {
    const rows = await this.repo.listBlocks(userId, decodeTimeIdCursor(cursor), limit + 1);
    const page = toPage(rows, limit, (r) => ({ t: r.cursor_ts, i: r.user_id }));
    return {
      items: await Promise.all(
        page.items.map(async (r) => ({
          user: await this.summaryOf(r),
          blockedAt: r.blocked_at.toISOString(),
        })),
      ),
      nextCursor: page.nextCursor,
    };
  }

  /** DELETE /v1/blocks/{userId}. Idempotent; the old friendship does not come back. */
  async unblock(userId: string, blockedId: string): Promise<void> {
    await this.repo.deleteBlock(userId, blockedId);
  }

  // ---- helpers ----

  /** A pending request older than 30 days is expired now, even before cleanup-daily. */
  private async livePending(
    from: string,
    to: string,
    now: Date,
    m: EntityManager,
  ): Promise<FriendRequest | null> {
    const r = await this.repo.findPending(from, to, m);
    if (!r) return null;
    if (isRequestExpired(r.createdAt, now)) {
      await this.repo.setStatus(r.id, 'expired', now, m);
      return null;
    }
    return r;
  }

  /**
   * Locks a request addressed to the caller and runs `apply` on it. Someone else's request is
   * 404; a request past its 30 days is marked expired (committed) and answers 410.
   */
  private async decide(
    callerId: string,
    requestId: string,
    now: Date,
    apply: (r: FriendRequest, m: EntityManager) => Promise<FriendRequest>,
  ): Promise<FriendRequest> {
    const result = await this.repo.transaction(async (m) => {
      const r = await this.repo.findRequestForUpdate(requestId, m);
      if (!r || r.toUserId !== callerId) throw AppError.notFound('Friend request');
      if (r.status === 'pending' && isRequestExpired(r.createdAt, now)) {
        await this.repo.setStatus(r.id, 'expired', now, m);
        return null;
      }
      if (r.status === 'expired') return null;
      if (r.status !== 'pending') throw AppError.notFound('Friend request');
      return apply(r, m);
    });
    if (!result) throw new AppError('REQUEST_EXPIRED', 'This friend request has expired.');
    return result;
  }

  private async summaryById(id: string): Promise<UserSummaryDto> {
    const u = await this.users.findById(id);
    return u ? this.users.toSummary(u) : { id, username: '', displayName: '', avatarUrl: null };
  }

  private toRequestDto(
    r: Pick<FriendRequest, 'id' | 'status' | 'createdAt'>,
    direction: RequestDirection,
    user: UserSummaryDto,
  ): FriendRequestDto {
    return {
      id: r.id,
      direction,
      user,
      status: r.status,
      createdAt: r.createdAt.toISOString(),
      expiresAt: requestExpiresAt(r.createdAt).toISOString(),
    };
  }
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
