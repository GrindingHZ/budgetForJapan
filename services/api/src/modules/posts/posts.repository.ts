import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager, In } from 'typeorm';
import { sqlIsoMicros } from '../../common/pagination/cursor';
import { returningCount } from '../../database/raw-result';
import { PostAudience } from './entities/post-audience.entity';
import { Post } from './entities/post.entity';
import { Reaction, ReactionKind } from './entities/reaction.entity';

/** A post row as the feed reads it: post columns + author profile + keyset value. */
export interface PostRow {
  id: string;
  author_id: string;
  payment_id: string | null;
  amount: string;
  currency: string;
  type: 'spent' | 'received';
  counterparty_name: string;
  category_name: string | null;
  category_canonical_id: string | null;
  color_hex: string | null;
  paid_on: string;
  caption: string | null;
  photo_key: string | null;
  created_at: Date;
  cursor_ts: string;
  author_username: string | null;
  author_display_name: string;
  author_avatar_key: string | null;
}

const POST_COLUMNS = `p.id, p.author_id, p.payment_id, p.amount::text AS amount, p.currency, p.type,
  p.counterparty_name, p.category_name, p.category_canonical_id, p.color_hex,
  to_char(p.paid_on, 'YYYY-MM-DD') AS paid_on, p.caption, p.photo_key, p.created_at,
  ${sqlIsoMicros('p.created_at')} AS cursor_ts,
  u.username AS author_username, u.display_name AS author_display_name,
  u.avatar_key AS author_avatar_key`;

/** BR-FRD-04: the viewer ($1) and the author blocked each other in neither direction. */
const NOT_BLOCKED = `NOT EXISTS (SELECT 1 FROM blocks b
   WHERE (b.blocker_id = $1 AND b.blocked_id = p.author_id)
      OR (b.blocker_id = p.author_id AND b.blocked_id = $1))`;

/** Reactor `r.user_id` and the viewer ($1) blocked each other in neither direction. */
const REACTOR_NOT_BLOCKED = `NOT EXISTS (SELECT 1 FROM blocks b
   WHERE (b.blocker_id = $1 AND b.blocked_id = r.user_id)
      OR (b.blocker_id = r.user_id AND b.blocked_id = $1))`;

@Injectable()
export class PostsRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  transaction<T>(fn: (m: EntityManager) => Promise<T>): Promise<T> {
    return this.dataSource.transaction(fn);
  }

  findById(id: string, manager?: EntityManager): Promise<Post | null> {
    return this.m(manager).findOne(Post, { where: { id } });
  }

  async insertPost(values: Partial<Post>, manager: EntityManager): Promise<void> {
    await manager.insert(Post, values);
  }

  async insertAudiences(
    postId: string,
    audience: { friends: boolean; groupIds: string[] },
    now: Date,
    manager: EntityManager,
  ): Promise<void> {
    const rows: Partial<PostAudience>[] = [
      ...(audience.friends ? [{ postId, audience: 'friends' as const, groupId: null }] : []),
      ...audience.groupIds.map((groupId) => ({ postId, audience: 'group' as const, groupId })),
    ].map((r) => ({ ...r, createdAt: now, updatedAt: now }));
    if (rows.length > 0) await manager.insert(PostAudience, rows);
  }

  listAudiences(postId: string): Promise<PostAudience[]> {
    return this.m().find(PostAudience, { where: { postId } });
  }

  /** The audiences of several posts in one query (a page of my posts). */
  listAudiencesOf(postIds: string[]): Promise<PostAudience[]> {
    if (postIds.length === 0) return Promise.resolve([]);
    return this.m().find(PostAudience, { where: { postId: In(postIds) } });
  }

  /** Soft delete (BR-PST-05): gone for everyone; the photo key is cleared with the photo. */
  async softDelete(postId: string, now: Date): Promise<void> {
    await this.m().update(Post, { id: postId }, { deletedAt: now, photoKey: null });
  }

  /**
   * TR-FED-01: posts the viewer may see now, newest first, each once, paged by
   * (created_at desc, id desc). Visible = own posts, Friends posts of current friends, and
   * posts to groups the viewer is in now; blocked authors (either way) are excluded. Only live
   * posts (made after `liveSince`, own ones too) are in the feed.
   * The candidate set is built per audience so the query grows with what the viewer can see.
   */
  feedPage(
    viewerId: string,
    liveSince: Date,
    cursor: { t: string; i: string } | null,
    limit: number,
  ): Promise<PostRow[]> {
    return this.m().query(
      `WITH visible AS (
         SELECT p.id FROM posts p WHERE p.author_id = $1 AND p.created_at > $5
         UNION
         SELECT pa.post_id FROM post_audiences pa
           JOIN group_members gm ON gm.group_id = pa.group_id AND gm.user_id = $1
          WHERE pa.audience = 'group'
         UNION
         SELECT pa.post_id
           FROM friendships f
           JOIN posts fp ON fp.author_id =
                CASE WHEN f.user_a_id = $1 THEN f.user_b_id ELSE f.user_a_id END
           JOIN post_audiences pa ON pa.post_id = fp.id AND pa.audience = 'friends'
          WHERE f.user_a_id = $1 OR f.user_b_id = $1
       )
       SELECT ${POST_COLUMNS}
         FROM visible v
         JOIN posts p ON p.id = v.id
         JOIN users u ON u.id = p.author_id
        WHERE p.deleted_at IS NULL AND u.status = 'active' AND ${NOT_BLOCKED}
          AND p.created_at > $5
          AND ($2::timestamptz IS NULL OR (p.created_at, p.id) < ($2::timestamptz, $3::uuid))
        ORDER BY p.created_at DESC, p.id DESC
        LIMIT $4`,
      [viewerId, cursor?.t ?? null, cursor?.i ?? null, limit, liveSince],
    );
  }

  /**
   * GET /v1/me/posts: the author's own posts that are not deleted, newest first, paged like the
   * feed by (created_at desc, id desc): `live` = made after `liveSince`, `archived` = the rest.
   * Only the author's rows are read, so no audience join is needed.
   */
  myPostsPage(
    authorId: string,
    state: 'live' | 'archived',
    liveSince: Date,
    cursor: { t: string; i: string } | null,
    limit: number,
  ): Promise<PostRow[]> {
    const window = state === 'live' ? 'p.created_at > $5' : 'p.created_at <= $5';
    return this.m().query(
      `SELECT ${POST_COLUMNS}
         FROM posts p JOIN users u ON u.id = p.author_id
        WHERE p.author_id = $1 AND p.deleted_at IS NULL AND ${window}
          AND ($2::timestamptz IS NULL OR (p.created_at, p.id) < ($2::timestamptz, $3::uuid))
        ORDER BY p.created_at DESC, p.id DESC
        LIMIT $4`,
      [authorId, cursor?.t ?? null, cursor?.i ?? null, limit, liveSince],
    );
  }

  /**
   * TR-FED-03: the same visibility rule for one post; null = not visible (404). The author
   * always sees their post; others only while it is live (made after `liveSince`).
   */
  async visiblePost(viewerId: string, postId: string, liveSince: Date): Promise<PostRow | null> {
    const rows: PostRow[] = await this.m().query(
      `SELECT ${POST_COLUMNS}
         FROM posts p JOIN users u ON u.id = p.author_id
        WHERE p.id = $2 AND p.deleted_at IS NULL AND u.status = 'active' AND ${NOT_BLOCKED}
          AND (p.author_id = $1 OR (p.created_at > $3 AND EXISTS (
                SELECT 1 FROM post_audiences pa
                 WHERE pa.post_id = p.id AND (
                   (pa.audience = 'friends' AND EXISTS (
                      SELECT 1 FROM friendships f
                       WHERE f.user_a_id = LEAST(p.author_id, $1::uuid)
                         AND f.user_b_id = GREATEST(p.author_id, $1::uuid)))
                   OR (pa.audience = 'group' AND EXISTS (
                      SELECT 1 FROM group_members gm
                       WHERE gm.group_id = pa.group_id AND gm.user_id = $1))))))`,
      [viewerId, postId, liveSince],
    );
    return rows[0] ?? null;
  }

  /** Counts per kind as the viewer sees them: reactions of blocked users are left out. */
  reactionCounts(
    viewerId: string,
    postIds: string[],
  ): Promise<{ post_id: string; kind: string; n: string }[]> {
    if (postIds.length === 0) return Promise.resolve([]);
    return this.m().query(
      `SELECT r.post_id, r.kind, count(*) AS n FROM reactions r
        WHERE r.post_id = ANY($2::uuid[]) AND ${REACTOR_NOT_BLOCKED}
        GROUP BY r.post_id, r.kind`,
      [viewerId, postIds],
    );
  }

  myReactions(viewerId: string, postIds: string[]): Promise<{ post_id: string; kind: string }[]> {
    if (postIds.length === 0) return Promise.resolve([]);
    return this.m().query(
      `SELECT post_id, kind FROM reactions WHERE user_id = $1 AND post_id = ANY($2::uuid[])`,
      [viewerId, postIds],
    );
  }

  findReaction(postId: string, userId: string): Promise<Reaction | null> {
    return this.m().findOne(Reaction, { where: { postId, userId } });
  }

  async upsertReaction(postId: string, userId: string, kind: ReactionKind, now: Date) {
    await this.m().query(
      `INSERT INTO reactions (post_id, user_id, kind, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $4)
       ON CONFLICT (post_id, user_id) DO UPDATE SET kind = EXCLUDED.kind, updated_at = EXCLUDED.updated_at`,
      [postId, userId, kind, now],
    );
  }

  async deleteReaction(postId: string, userId: string): Promise<number> {
    return returningCount(
      await this.m().query(
        `DELETE FROM reactions WHERE post_id = $1 AND user_id = $2 RETURNING post_id`,
        [postId, userId],
      ),
    );
  }

  /** Reactor ids of a post as the author ($1) sees them. */
  async reactorIds(authorId: string, postId: string): Promise<string[]> {
    const rows: { user_id: string }[] = await this.m().query(
      `SELECT r.user_id FROM reactions r WHERE r.post_id = $2 AND ${REACTOR_NOT_BLOCKED}`,
      [authorId, postId],
    );
    return rows.map((r) => r.user_id);
  }

  /** BR-REA-02: who reacted, newest first (author only; blocked reactors left out). */
  listReactors(
    authorId: string,
    postId: string,
    cursor: { t: string; i: string } | null,
    limit: number,
  ): Promise<
    {
      user_id: string;
      username: string | null;
      display_name: string;
      avatar_key: string | null;
      kind: ReactionKind;
      updated_at: Date;
      cursor_ts: string;
    }[]
  > {
    return this.m().query(
      `SELECT r.user_id, u.username, u.display_name, u.avatar_key, r.kind, r.updated_at,
              ${sqlIsoMicros('r.updated_at')} AS cursor_ts
         FROM reactions r JOIN users u ON u.id = r.user_id
        WHERE r.post_id = $2 AND u.status = 'active' AND ${REACTOR_NOT_BLOCKED}
          AND ($3::timestamptz IS NULL OR (r.updated_at, r.user_id) < ($3::timestamptz, $4::uuid))
        ORDER BY r.updated_at DESC, r.user_id DESC
        LIMIT $5`,
      [authorId, postId, cursor?.t ?? null, cursor?.i ?? null, limit],
    );
  }
}
