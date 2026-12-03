import { CategoriesService } from '../../categories/categories.service';
import { Category } from '../../categories/entities/category.entity';
import { FriendsService } from '../../friends/friends.service';
import { GroupsService } from '../../groups/groups.service';
import { MediaService } from '../../media/media.service';
import { NotificationsService } from '../../notifications/notifications.service';
import { Payment } from '../../payments/entities/payment.entity';
import { PaymentsService } from '../../payments/payments.service';
import { User } from '../../users/entities/user.entity';
import { CreatePostDto } from '../dto/posts.dto';
import { Post } from '../entities/post.entity';
import { PostRow, PostsRepository } from '../posts.repository';
import { PostsService } from '../posts.service';

const NOW = new Date('2026-11-30T04:00:00Z');
const PID = '0193f6b2-aaaa-7000-8000-000000000001';
const PAY = '0193f6b2-bbbb-7000-8000-000000000002';

const author = Object.assign(new User(), { id: 'a', username: 'ana', displayName: 'Ana' });
const viewer = Object.assign(new User(), { id: 'v', username: 'vic', displayName: 'Vic' });

function payment(over: Partial<Payment> = {}): Payment {
  return Object.assign(new Payment(), {
    id: PAY,
    userId: 'a',
    amount: '12.50',
    currency: 'MYR',
    type: 'spent',
    ownTransfer: false,
    counterpartyName: 'ZUS',
    categoryId: 'food',
    paidAt: new Date('2026-11-29T10:00:00Z'),
    rawNotificationText: 'SECRET RAW TEXT',
    deletedAt: null,
    ...over,
  });
}

function row(over: Partial<PostRow> = {}): PostRow {
  return {
    id: PID,
    author_id: 'a',
    payment_id: PAY,
    amount: '12.50',
    currency: 'MYR',
    type: 'spent',
    counterparty_name: 'ZUS',
    category_name: 'Food & Dining',
    category_canonical_id: 'food',
    color_hex: '#E5483B',
    paid_on: '2026-11-29',
    caption: null,
    photo_key: null,
    created_at: NOW,
    cursor_ts: '2026-11-30T04:00:00.000000Z',
    author_username: 'ana',
    author_display_name: 'Ana',
    author_avatar_key: null,
    ...over,
  };
}

const dto = (over: Partial<CreatePostDto> = {}): CreatePostDto => ({
  id: PID,
  paymentId: PAY,
  caption: ' hi ',
  audience: { friends: true, groupIds: [] },
  ...over,
});

describe('PostsService (BR-PST, BR-REA, TR-FED)', () => {
  let repo: jest.Mocked<PostsRepository>;
  let payments: jest.Mocked<PaymentsService>;
  let categories: jest.Mocked<CategoriesService>;
  let friends: jest.Mocked<FriendsService>;
  let groups: jest.Mocked<GroupsService>;
  let media: jest.Mocked<MediaService>;
  let notifications: jest.Mocked<NotificationsService>;
  let svc: PostsService;

  beforeEach(() => {
    repo = {
      transaction: jest.fn((fn: (m: unknown) => unknown) => fn({})),
      findById: jest.fn().mockResolvedValue(null),
      insertPost: jest.fn(),
      insertAudiences: jest.fn(),
      listAudiences: jest.fn().mockResolvedValue([{ audience: 'friends', groupId: null }]),
      listAudiencesOf: jest
        .fn()
        .mockImplementation((ids: string[]) =>
          Promise.resolve(ids.map((postId) => ({ postId, audience: 'friends', groupId: null }))),
        ),
      myPostsPage: jest.fn().mockResolvedValue([]),
      visiblePost: jest.fn().mockResolvedValue(row()),
      reactionCounts: jest.fn().mockResolvedValue([{ post_id: PID, kind: 'like', n: '2' }]),
      myReactions: jest.fn().mockResolvedValue([]),
      feedPage: jest.fn().mockResolvedValue([]),
      softDelete: jest.fn(),
      findReaction: jest.fn().mockResolvedValue(null),
      upsertReaction: jest.fn(),
      deleteReaction: jest.fn(),
      reactorIds: jest.fn().mockResolvedValue(['v', 'w']),
      listReactors: jest.fn().mockResolvedValue([]),
    } as unknown as jest.Mocked<PostsRepository>;
    payments = {
      findOwnedLive: jest.fn().mockResolvedValue(payment()),
    } as unknown as jest.Mocked<PaymentsService>;
    categories = {
      findOne: jest.fn().mockResolvedValue(
        Object.assign(new Category(), {
          id: 'food',
          name: 'Food & Dining',
          colorHex: '#E5483B',
          canonicalId: 'food',
        }),
      ),
    } as unknown as jest.Mocked<CategoriesService>;
    friends = {
      friendIds: jest.fn().mockResolvedValue(['v', 'blocked']),
      blockedEitherWayIds: jest.fn().mockResolvedValue(['blocked']),
    } as unknown as jest.Mocked<FriendsService>;
    groups = {
      isMember: jest.fn().mockResolvedValue(true),
      memberIds: jest.fn().mockResolvedValue(['a', 'g']),
    } as unknown as jest.Mocked<GroupsService>;
    media = {
      verifyPostPhoto: jest.fn(),
      photoUrl: jest.fn((k: string) => Promise.resolve(`https://s3/${k}`)),
      deletePhoto: jest.fn(),
      avatarUrl: jest.fn((k: string | null) => Promise.resolve(k ? `https://s3/${k}` : null)),
    } as unknown as jest.Mocked<MediaService>;
    notifications = { notify: jest.fn() } as unknown as jest.Mocked<NotificationsService>;
    svc = new PostsService(repo, payments, categories, friends, groups, media, notifications, {
      now: () => NOW,
    });
  });

  it('creates a snapshot post with a verified photo and pushes the audience (not author, not blocked)', async () => {
    const photoKey = 'posts/a/x.jpg';
    const result = await svc.create(
      author,
      dto({ photoKey, audience: { friends: true, groupIds: ['G1'] } }),
    );
    expect(result.created).toBe(true);
    const inserted = repo.insertPost.mock.calls[0][0];
    expect(inserted).toMatchObject({
      id: PID,
      authorId: 'a',
      paymentId: PAY,
      amount: '12.50',
      counterpartyName: 'ZUS',
      categoryName: 'Food & Dining',
      categoryCanonicalId: 'food',
      paidOn: '2026-11-29',
      caption: 'hi',
      photoKey,
      createdAt: NOW,
    });
    expect(JSON.stringify(inserted)).not.toContain('SECRET');
    expect(repo.insertAudiences).toHaveBeenCalledWith(
      PID,
      { friends: true, groupIds: ['g1'] },
      NOW,
      {},
    );
    expect(media.verifyPostPhoto).toHaveBeenCalledWith('a', photoKey);
    expect(notifications.notify).toHaveBeenCalledWith('new_post', ['v', 'g'], {
      authorName: 'Ana',
      amount: '12.50',
      type: 'spent',
      counterpartyName: 'ZUS',
      postId: PID,
    });
    expect(result.post).toMatchObject({
      isMine: true,
      paymentId: PAY,
      audience: { friends: true, groupIds: [] },
      reactions: { like: 2 },
      myReaction: null,
    });
  });

  it('falls back to the default category, or none', async () => {
    categories.findOne.mockResolvedValueOnce(null);
    await svc.create(author, dto());
    expect(repo.insertPost.mock.calls[0][0]).toMatchObject({ categoryName: 'Food' });
    categories.findOne.mockResolvedValueOnce(null);
    payments.findOwnedLive.mockResolvedValueOnce(payment({ categoryId: 'custom-x' }));
    await svc.create(author, dto());
    expect(repo.insertPost.mock.calls[1][0]).toMatchObject({ categoryName: null, colorHex: null });
    payments.findOwnedLive.mockResolvedValueOnce(payment({ categoryId: null }));
    await svc.create(author, dto());
    expect(repo.insertPost.mock.calls[2][0]).toMatchObject({ categoryCanonicalId: null });
  });

  it('refuses: no audience, payment not synced, own transfer, foreign group', async () => {
    await expect(
      svc.create(author, dto({ audience: { friends: false, groupIds: [] } })),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    payments.findOwnedLive.mockResolvedValueOnce(null);
    await expect(svc.create(author, dto())).rejects.toMatchObject({ code: 'PAYMENT_NOT_SYNCED' });
    payments.findOwnedLive.mockResolvedValueOnce(payment({ ownTransfer: true }));
    await expect(svc.create(author, dto())).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
      details: { reason: 'own_transfer' },
    });
    groups.isMember.mockResolvedValueOnce(false);
    await expect(
      svc.create(author, dto({ audience: { friends: false, groupIds: ['x'] } })),
    ).rejects.toMatchObject({ code: 'NOT_FOUND' });
    expect(repo.insertPost).not.toHaveBeenCalled();
  });

  it('TR-API-02: identical repeat → created false; different body or owner → ID_CONFLICT', async () => {
    const stored = Object.assign(new Post(), {
      id: PID,
      authorId: 'a',
      paymentId: PAY,
      caption: 'hi',
      photoKey: null,
      deletedAt: null,
    });
    repo.findById.mockResolvedValue(stored);
    expect((await svc.create(author, dto())).created).toBe(false);
    await expect(svc.create(author, dto({ caption: 'other' }))).rejects.toMatchObject({
      code: 'ID_CONFLICT',
    });
    await expect(svc.create(viewer, dto())).rejects.toMatchObject({ code: 'ID_CONFLICT' });
    repo.findById.mockResolvedValue(Object.assign(stored, { deletedAt: NOW }));
    await expect(svc.create(author, dto())).rejects.toMatchObject({ code: 'ID_CONFLICT' });
  });

  it('a racing duplicate insert is answered like a repeat; other errors propagate', async () => {
    repo.insertPost.mockRejectedValueOnce({ code: '23505' });
    repo.findById.mockResolvedValueOnce(null).mockResolvedValueOnce(
      Object.assign(new Post(), {
        id: PID,
        authorId: 'a',
        paymentId: PAY,
        caption: 'hi',
        photoKey: null,
        deletedAt: null,
      }),
    );
    expect((await svc.create(author, dto())).created).toBe(false);
    repo.insertPost.mockRejectedValueOnce(new Error('db'));
    await expect(svc.create(author, dto())).rejects.toThrow('db');
    repo.insertPost.mockRejectedValueOnce({ code: '23505' });
    repo.findById.mockResolvedValueOnce(null).mockResolvedValueOnce(null);
    await expect(svc.create(author, dto())).rejects.toMatchObject({ code: '23505' });
  });

  it('a failing push never fails the create', async () => {
    friends.friendIds.mockRejectedValueOnce(new Error('down'));
    await expect(svc.create(author, dto())).resolves.toMatchObject({ created: true });
  });

  it('feed: pages, hides payment id and audience from viewers, signs photo links', async () => {
    repo.feedPage.mockResolvedValueOnce([
      row({ photo_key: 'posts/a/p.jpg' }),
      row({ id: 'second' }),
    ]);
    repo.myReactions.mockResolvedValueOnce([{ post_id: PID, kind: 'wow' }]);
    const page = await svc.feed('v', undefined, 1);
    expect(page.items).toHaveLength(1);
    expect(page.items[0]).toMatchObject({
      isMine: false,
      paymentId: null,
      audience: null,
      photoUrl: 'https://s3/posts/a/p.jpg',
      myReaction: 'wow',
      author: { id: 'a', displayName: 'Ana' },
    });
    expect(page.nextCursor).not.toBeNull();
    await svc.feed('v', page.nextCursor ?? undefined);
    expect(repo.feedPage).toHaveBeenLastCalledWith(
      'v',
      // 24 hours before the clock: only live posts (POST_VISIBLE_HOURS).
      new Date(NOW.getTime() - 24 * 3_600_000),
      { t: '2026-11-30T04:00:00.000000Z', i: PID },
      21,
    );
  });

  it('get / delete: 404 when not visible or not the author; delete removes the photo', async () => {
    repo.visiblePost.mockResolvedValueOnce(null);
    await expect(svc.get('x', PID)).rejects.toMatchObject({ code: 'NOT_FOUND' });
    repo.findById.mockResolvedValueOnce(
      Object.assign(new Post(), {
        id: PID,
        authorId: 'a',
        photoKey: 'posts/a/p.jpg',
        deletedAt: null,
      }),
    );
    await svc.delete('a', PID);
    expect(media.deletePhoto).toHaveBeenCalledWith('posts/a/p.jpg');
    expect(repo.softDelete).toHaveBeenCalledWith(PID, NOW);
    repo.findById.mockResolvedValueOnce(
      Object.assign(new Post(), { id: PID, authorId: 'a', deletedAt: null }),
    );
    await expect(svc.delete('v', PID)).rejects.toMatchObject({ code: 'NOT_FOUND' });
    await expect(svc.delete('a', PID)).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });

  it('react: set, replace and no-op; pushes the author with the others count', async () => {
    repo.myReactions.mockResolvedValue([{ post_id: PID, kind: 'like' }]);
    const state = await svc.react(viewer, PID, 'like');
    expect(repo.upsertReaction).toHaveBeenCalledWith(PID, 'v', 'like', NOW);
    expect(notifications.notify).toHaveBeenCalledWith('reaction', ['a'], {
      reactorName: 'Vic',
      othersCount: 1,
      postId: PID,
    });
    expect(state).toMatchObject({ postId: PID, myReaction: 'like', reactions: { like: 2 } });

    repo.findReaction.mockResolvedValueOnce({ kind: 'like' } as never);
    await svc.react(viewer, PID, 'like');
    expect(repo.upsertReaction).toHaveBeenCalledTimes(1);

    repo.findReaction.mockResolvedValueOnce({ kind: 'like' } as never);
    await svc.react(viewer, PID, 'wow');
    expect(repo.upsertReaction).toHaveBeenCalledTimes(2);

    // The author reacting to their own post gets no push.
    notifications.notify.mockClear();
    await svc.react(author, PID, 'smart');
    expect(notifications.notify).not.toHaveBeenCalled();

    repo.visiblePost.mockResolvedValueOnce(null);
    await expect(svc.react(viewer, PID, 'like')).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });

  it('unreact and the author-only reactor list (BR-REA-02)', async () => {
    await svc.unreact('v', PID);
    expect(repo.deleteReaction).toHaveBeenCalledWith(PID, 'v');
    await expect(svc.reactors('v', PID, undefined)).rejects.toMatchObject({ code: 'FORBIDDEN' });
    repo.listReactors.mockResolvedValueOnce([
      {
        user_id: 'v',
        username: null,
        display_name: 'Vic',
        avatar_key: null,
        kind: 'like',
        updated_at: NOW,
        cursor_ts: 'x',
      },
    ]);
    expect((await svc.reactors('a', PID, undefined)).items).toEqual([
      {
        user: { id: 'v', username: '', displayName: 'Vic', avatarUrl: null },
        kind: 'like',
        reactedAt: NOW.toISOString(),
      },
    ]);
  });
});
