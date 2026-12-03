import { Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error';
import { decodeTimeIdCursor, DEFAULT_PAGE_LIMIT, toPage } from '../../common/pagination/cursor';
import { normalizeMoney } from '../../common/money/money.rules';
import { Clock } from '../../common/time/clock';
import { getDefaultCategory, effectiveCanonicalId } from '../categories/categories.rules';
import { CategoriesService } from '../categories/categories.service';
import { FriendsService } from '../friends/friends.service';
import { GroupsService } from '../groups/groups.service';
import { MediaService } from '../media/media.service';
import { NotificationsService } from '../notifications/notifications.service';
import { Payment } from '../payments/entities/payment.entity';
import { PaymentsService } from '../payments/payments.service';
import { User } from '../users/entities/user.entity';
import { isUniqueViolation } from '../users/users.service';
import {
  CreatePostDto,
  FeedPageDto,
  PostAudienceDto,
  PostDto,
  ReactionStateDto,
  ReactorPageDto,
} from './dto/posts.dto';
import { Post } from './entities/post.entity';
import { PostRow, PostsRepository } from './posts.repository';
import {
  AudienceInput,
  audienceProblem,
  liveSince,
  MyPostState,
  normalizeAudience,
  normalizeCaption,
  othersCount,
  postablePaymentProblem,
  ReactionKindName,
  reactionChange,
  reactionCounts,
  sameCreateRequest,
  SnapshotCategory,
  snapshotOf,
  visibleUntil,
} from './posts.rules';

export interface CreatePostResult {
  post: PostDto;
  /** false = an identical earlier create (TR-API-02): answer 200 instead of 201. */
  created: boolean;
}

/** Posts, audiences, feed and reactions (BR-PST, BR-REA, TR-FED-01..03). */
@Injectable()
export class PostsService {
  private readonly logger = new Logger(PostsService.name);

  constructor(
    private readonly repo: PostsRepository,
    private readonly payments: PaymentsService,
    private readonly categories: CategoriesService,
    private readonly friends: FriendsService,
    private readonly groups: GroupsService,
    private readonly media: MediaService,
    private readonly notifications: NotificationsService,
    private readonly clock: Clock,
  ) {}

  /** POST /v1/posts: snapshot of the server's copy of the payment (BR-PST-01..05). */
  async create(caller: User, dto: CreatePostDto): Promise<CreatePostResult> {
    const audience = normalizeAudience(dto.audience);
    const caption = normalizeCaption(dto.caption);
    const photoKey = dto.photoKey ? dto.photoKey.trim() : null;
    const request = { paymentId: dto.paymentId, caption, photoKey, audience };

    const existing = await this.repo.findById(dto.id);
    if (existing) return this.repeatCreate(caller, existing, request);

    const problem = audienceProblem(audience);
    if (problem) throw AppError.validation(problem, { field: 'audience' });

    const payment = await this.payments.findOwnedLive(caller.id, dto.paymentId);
    if (!payment) {
      throw new AppError(
        'PAYMENT_NOT_SYNCED',
        'This payment is not on the server yet. Sync, then share again.',
        { paymentId: dto.paymentId },
      );
    }
    if (postablePaymentProblem(payment)) {
      throw AppError.validation('Own transfers cannot be shared.', {
        field: 'paymentId',
        reason: 'own_transfer',
      });
    }
    for (const groupId of audience.groupIds) {
      if (!(await this.groups.isMember(groupId, caller.id))) throw AppError.notFound('Group');
    }
    if (photoKey) await this.media.verifyPostPhoto(caller.id, photoKey);

    const snapshot = snapshotOf(payment, await this.categoryOf(caller.id, payment));
    const now = this.clock.now();
    try {
      await this.repo.transaction(async (m) => {
        await this.repo.insertPost(
          {
            id: dto.id,
            authorId: caller.id,
            paymentId: payment.id,
            ...snapshot,
            caption,
            photoKey,
            deletedAt: null,
            createdAt: now,
            updatedAt: now,
          },
          m,
        );
        await this.repo.insertAudiences(dto.id, audience, now, m);
      });
    } catch (err) {
      if (!isUniqueViolation(err)) throw err;
      const raced = await this.repo.findById(dto.id);
      if (!raced) throw err;
      return this.repeatCreate(caller, raced, request);
    }

    await this.notifyNewPost(caller, dto.id, snapshot, audience);
    const row = await this.repo.visiblePost(caller.id, dto.id, this.liveSince());
    if (!row) throw new Error('Created post is not visible to its author');
    return { post: (await this.toDtos(caller.id, [row]))[0], created: true };
  }

  /** GET /v1/feed (TR-FED-01/02). */
  async feed(
    viewerId: string,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<FeedPageDto> {
    const rows = await this.repo.feedPage(
      viewerId,
      this.liveSince(),
      decodeTimeIdCursor(cursor),
      limit + 1,
    );
    const page = toPage(rows, limit, (r) => ({ t: r.cursor_ts, i: r.id }));
    return { items: await this.toDtos(viewerId, page.items), nextCursor: page.nextCursor };
  }

  /**
   * GET /v1/me/posts?state=live|archived: my own posts, newest first, with their audience
   * (author only). Live = still seen by others (under 24 hours); archived = the rest.
   */
  async myPosts(
    authorId: string,
    state: MyPostState,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<FeedPageDto> {
    const rows = await this.repo.myPostsPage(
      authorId,
      state,
      this.liveSince(),
      decodeTimeIdCursor(cursor),
      limit + 1,
    );
    const page = toPage(rows, limit, (r) => ({ t: r.cursor_ts, i: r.id }));
    return { items: await this.toDtos(authorId, page.items), nextCursor: page.nextCursor };
  }

  /** GET /v1/posts/{id}: 404 when the viewer may not see it (TR-FED-03). */
  async get(viewerId: string, postId: string): Promise<PostDto> {
    const row = await this.visibleOr404(viewerId, postId);
    return (await this.toDtos(viewerId, [row]))[0];
  }

  /** DELETE /v1/posts/{id}: the author only; the photo is deleted too (BR-PST-05, TC-PST-09). */
  async delete(callerId: string, postId: string): Promise<void> {
    const post = await this.repo.findById(postId);
    if (!post || post.authorId !== callerId || post.deletedAt) throw AppError.notFound('Post');
    if (post.photoKey) await this.media.deletePhoto(post.photoKey);
    await this.repo.softDelete(postId, this.clock.now());
  }

  /** PUT /v1/posts/{id}/reaction (BR-REA-01): set or replace the viewer's one reaction. */
  async react(viewer: User, postId: string, kind: ReactionKindName): Promise<ReactionStateDto> {
    const row = await this.visibleOr404(viewer.id, postId);
    const current = await this.repo.findReaction(postId, viewer.id);
    const change = reactionChange(current?.kind ?? null, kind);
    if (change !== 'unchanged') {
      await this.repo.upsertReaction(postId, viewer.id, kind, this.clock.now());
      if (row.author_id !== viewer.id) {
        // Spec 7.5: at most one notification per post per 10 minutes (throttled in notifications).
        const reactors = await this.repo.reactorIds(row.author_id, postId);
        await this.notifications.notify('reaction', [row.author_id], {
          reactorName: viewer.displayName,
          othersCount: othersCount(reactors, viewer.id, row.author_id),
          postId,
        });
      }
    }
    return this.reactionState(viewer.id, postId);
  }

  /** DELETE /v1/posts/{id}/reaction: removes the viewer's reaction (idempotent). */
  async unreact(viewerId: string, postId: string): Promise<ReactionStateDto> {
    await this.visibleOr404(viewerId, postId);
    await this.repo.deleteReaction(postId, viewerId);
    return this.reactionState(viewerId, postId);
  }

  /** GET /v1/posts/{id}/reactions: who reacted, author only (BR-REA-02, TC-REA-02). */
  async reactors(
    viewerId: string,
    postId: string,
    cursor: string | undefined,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<ReactorPageDto> {
    const row = await this.visibleOr404(viewerId, postId);
    if (row.author_id !== viewerId) {
      throw new AppError('FORBIDDEN', 'Only the author can see who reacted.');
    }
    const rows = await this.repo.listReactors(
      viewerId,
      postId,
      decodeTimeIdCursor(cursor),
      limit + 1,
    );
    const page = toPage(rows, limit, (r) => ({ t: r.cursor_ts, i: r.user_id }));
    return {
      items: await Promise.all(
        page.items.map(async (r) => ({
          user: {
            id: r.user_id,
            username: r.username ?? '',
            displayName: r.display_name,
            avatarUrl: await this.media.avatarUrl(r.avatar_key),
          },
          kind: r.kind,
          reactedAt: r.updated_at.toISOString(),
        })),
      ),
      nextCursor: page.nextCursor,
    };
  }

  // ---- helpers ----

  private async repeatCreate(
    caller: User,
    existing: Post,
    request: {
      paymentId: string;
      caption: string | null;
      photoKey: string | null;
      audience: AudienceInput;
    },
  ): Promise<CreatePostResult> {
    if (existing.authorId !== caller.id || existing.deletedAt) {
      throw new AppError('ID_CONFLICT', 'This post id is already used.');
    }
    const audiences = await this.repo.listAudiences(existing.id);
    const stored = {
      paymentId: existing.paymentId,
      caption: existing.caption,
      photoKey: existing.photoKey,
      audience: audienceOf(audiences),
    };
    if (!sameCreateRequest(stored, request)) {
      throw new AppError('ID_CONFLICT', 'This post id was used for a different post.');
    }
    return { post: await this.get(caller.id, existing.id), created: false };
  }

  /** Posts made after this are live (POST_VISIBLE_HOURS), from the injected clock. */
  private liveSince(): Date {
    return liveSince(this.clock.now());
  }

  private async visibleOr404(viewerId: string, postId: string): Promise<PostRow> {
    const row = await this.repo.visiblePost(viewerId, postId, this.liveSince());
    if (!row) throw AppError.notFound('Post');
    return row;
  }

  private async categoryOf(userId: string, p: Payment): Promise<SnapshotCategory | null> {
    if (!p.categoryId) return null;
    const c = await this.categories.findOne(userId, p.categoryId);
    if (c) return { name: c.name, colorHex: c.colorHex, canonicalId: effectiveCanonicalId(c) };
    const d = getDefaultCategory(p.categoryId);
    return d ? { name: d.name, colorHex: d.colorHex, canonicalId: d.id } : null;
  }

  /** "New post" notification to everyone in the audience except the author and blocked users. */
  private async notifyNewPost(
    author: User,
    postId: string,
    snapshot: { amount: string; type: 'spent' | 'received'; counterpartyName: string },
    audience: AudienceInput,
  ): Promise<void> {
    try {
      const recipients = [
        ...(audience.friends ? await this.friends.friendIds(author.id) : []),
        ...(await this.groups.memberIds(audience.groupIds)),
      ];
      const blocked = new Set(await this.friends.blockedEitherWayIds(author.id));
      await this.notifications.notify(
        'new_post',
        recipients.filter((id) => id !== author.id && !blocked.has(id)),
        {
          authorName: author.displayName,
          amount: normalizeMoney(snapshot.amount),
          type: snapshot.type,
          counterpartyName: snapshot.counterpartyName,
          postId,
        },
      );
    } catch (err) {
      this.logger.warn(
        { err: err instanceof Error ? err.message : String(err) },
        'Post notification failed',
      );
    }
  }

  private async reactionState(viewerId: string, postId: string): Promise<ReactionStateDto> {
    const [counts, mine] = await Promise.all([
      this.repo.reactionCounts(viewerId, [postId]),
      this.repo.myReactions(viewerId, [postId]),
    ]);
    return {
      postId,
      reactions: reactionCounts(counts),
      myReaction: (mine[0]?.kind as ReactionKindName | undefined) ?? null,
    };
  }

  /** Feed DTOs with reaction counts, the viewer's reaction and photo links (TR-FED-02). */
  private async toDtos(viewerId: string, rows: PostRow[]): Promise<PostDto[]> {
    const ids = rows.map((r) => r.id);
    const [counts, mine] = await Promise.all([
      this.repo.reactionCounts(viewerId, ids),
      this.repo.myReactions(viewerId, ids),
    ]);
    const ownIds = rows.filter((r) => r.author_id === viewerId).map((r) => r.id);
    const ownAudiences = await this.repo.listAudiencesOf(ownIds);
    const audiences = new Map<string, PostAudienceDto>(
      ownIds.map((id) => [id, audienceOf(ownAudiences.filter((a) => a.postId === id))]),
    );
    return Promise.all(
      rows.map(async (r) => {
        const isMine = r.author_id === viewerId;
        return {
          id: r.id,
          author: {
            id: r.author_id,
            username: r.author_username ?? '',
            displayName: r.author_display_name,
            avatarUrl: await this.media.avatarUrl(r.author_avatar_key),
          },
          isMine,
          paymentId: isMine ? r.payment_id : null,
          amount: normalizeMoney(r.amount),
          currency: r.currency,
          type: r.type,
          counterpartyName: r.counterparty_name,
          categoryName: r.category_name,
          categoryCanonicalId: r.category_canonical_id,
          colorHex: r.color_hex,
          paidOn: r.paid_on,
          caption: r.caption,
          photoUrl: r.photo_key ? await this.media.photoUrl(r.photo_key) : null,
          audience: isMine ? (audiences.get(r.id) ?? null) : null,
          reactions: reactionCounts(counts.filter((c) => c.post_id === r.id)),
          myReaction:
            (mine.find((x) => x.post_id === r.id)?.kind as ReactionKindName | undefined) ?? null,
          createdAt: r.created_at.toISOString(),
          visibleUntil: visibleUntil(r.created_at).toISOString(),
        };
      }),
    );
  }
}

function audienceOf(rows: { audience: string; groupId: string | null }[]): PostAudienceDto {
  return normalizeAudience({
    friends: rows.some((a) => a.audience === 'friends'),
    groupIds: rows.flatMap((a) => (a.audience === 'group' && a.groupId ? [a.groupId] : [])),
  });
}
