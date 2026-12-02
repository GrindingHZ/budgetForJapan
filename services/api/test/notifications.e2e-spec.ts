import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { encodeCursor } from '../src/common/pagination/cursor';
import { NotificationsService } from '../src/modules/notifications/notifications.service';
import { AccountDeletionService } from '../src/modules/users/account-deletion.service';
import { api, startApp, uname } from './helpers/app';
import {
  befriend,
  groupWith,
  inbox,
  memoryStorage,
  socialUser,
  SocialUser,
  syncPayments,
} from './helpers/social';
import { uuidv7 } from './helpers/sync';

/** Every 7.5 event in one flow: who receives what (TC-PSH-01). */
async function runAllEvents(app: INestApplication, a: SocialUser, b: SocialUser) {
  const fr = await api(app, a.username)
    .post('/v1/friend-requests')
    .send({ username: b.username })
    .expect(201); // friend_request_received → b
  await api(app, b.username).post(`/v1/friend-requests/${fr.body.id}/accept`).expect(200); // accepted → a
  const g = await api(app, a.username).post('/v1/groups').send({ name: 'Pushers' }).expect(201);
  const jr = await api(app, b.username)
    .post('/v1/join-requests')
    .send({ code: g.body.code })
    .expect(201); // join_request → a
  await api(app, a.username).post(`/v1/join-requests/${jr.body.id}/approve`).expect(200); // join_approved → b
  const [paymentId] = await syncPayments(app, a, [{ amount: '12.50', counterpartyName: 'ZUS' }]);
  const postId = uuidv7();
  await api(app, a.username)
    .post('/v1/posts')
    .send({ id: postId, paymentId, audience: { friends: true, groupIds: [g.body.id] } })
    .expect(201); // new_post → b (once)
  await api(app, b.username).put(`/v1/posts/${postId}/reaction`).send({ kind: 'like' }).expect(200); // reaction → a
  await app.get(NotificationsService).notify('insight_ready', [a.id, b.id], { month: '2026-11' });
  return { postId, groupId: g.body.id as string, requestId: fr.body.id as string };
}

describe('Notification inbox (spec 7.5, ADR 0021, TC-PSH-*)', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterAll(async () => app.close());

  interface Item {
    id: string;
    type: string;
    title: string;
    body: string;
    target: { type: string; id: string } | null;
    createdAt: string;
  }

  async function list(u: { username: string }, query = '') {
    const res = await api(app, u.username).get(`/v1/me/notifications${query}`).expect(200);
    return res.body as { items: Item[]; nextCursor: string | null };
  }

  it('TC-PSH-01: each event reaches the right receivers with its text and target', async () => {
    const a = await socialUser(app, 'psa', 'Ana');
    const b = await socialUser(app, 'psb', 'Ben');
    const ids = await runAllEvents(app, a, b);
    const summary = (items: Item[]) => items.map((n) => [n.type, n.body, n.target]);
    expect(summary((await list(a)).items)).toEqual([
      [
        'friend_request_accepted',
        'Ben accepted your friend request',
        { type: 'friends', id: b.id },
      ],
      ['join_request', 'Ben asked to join Pushers', { type: 'group', id: ids.groupId }],
      ['reaction', 'Ben reacted to your post', { type: 'post', id: ids.postId }],
      ['insight_ready', 'Your November 2026 summary is ready', { type: 'insight', id: '2026-11' }],
    ]);
    const toB = (await list(b)).items;
    expect(summary(toB)).toEqual([
      [
        'friend_request_received',
        'Ana wants to be friends',
        { type: 'friends', id: ids.requestId },
      ],
      ['join_approved', 'You joined Pushers', { type: 'group', id: ids.groupId }],
      ['new_post', 'Ana shared a payment: RM 12.50 at ZUS', { type: 'post', id: ids.postId }],
      ['insight_ready', 'Your November 2026 summary is ready', { type: 'insight', id: '2026-11' }],
    ]);
    expect(toB[0]).toEqual({
      id: expect.stringMatching(/^[0-9a-f-]{36}$/),
      type: 'friend_request_received',
      title: 'BoLui',
      body: 'Ana wants to be friends',
      target: { type: 'friends', id: ids.requestId },
      createdAt: expect.stringMatching(/^\d{4}-\d{2}-\d{2}T.*Z$/),
    });
  });

  it('TC-PSH-01 / BR-PSH-01: with every toggle off, nothing is stored', async () => {
    const a = await socialUser(app, 'poa');
    const b = await socialUser(app, 'pob');
    const off = {
      friendRequestReceived: false,
      friendRequestAccepted: false,
      joinRequest: false,
      joinApproved: false,
      newPost: false,
      reaction: false,
      insightReady: false,
    };
    for (const u of [a, b]) {
      await api(app, u.username).patch('/v1/me/notification-settings').send(off).expect(200);
    }
    await runAllEvents(app, a, b);
    expect(await inbox(app, a)).toEqual([]);
    expect(await inbox(app, b)).toEqual([]);
  });

  it('pages oldest first after the cursor; an empty page has no cursor', async () => {
    const a = await socialUser(app, 'pga');
    const b = await socialUser(app, 'pgb');
    await runAllEvents(app, a, b);
    const all = (await list(a)).items;
    expect(all).toHaveLength(4);

    const p1 = await list(a, '?limit=3');
    expect(p1.items.map((n) => n.id)).toEqual(all.slice(0, 3).map((n) => n.id));
    const p2 = await list(a, `?limit=3&after=${p1.nextCursor}`);
    expect(p2.items.map((n) => n.id)).toEqual([all[3].id]);
    expect(p2.nextCursor).not.toBeNull();
    expect(await list(a, `?after=${p2.nextCursor}`)).toEqual({ items: [], nextCursor: null });

    await app.get(NotificationsService).notify('insight_ready', [a.id], { month: '2026-12' });
    const later = await list(a, `?after=${p2.nextCursor}`);
    expect(later.items.map((n) => n.body)).toEqual(['Your December 2026 summary is ready']);

    for (const q of ['?limit=0', '?limit=51', '?after=not-a-cursor']) {
      const res = await api(app, a.username).get(`/v1/me/notifications${q}`).expect(400);
      expect(res.body.error.code).toBe('VALIDATION_FAILED');
    }
  });

  it('without a cursor only the last 24 hours are returned; a cursor reaches further back', async () => {
    const u = await socialUser(app, 'pwin');
    await ds.query(
      `INSERT INTO user_notifications (user_id, type, title, body, target_type, target_id, created_at)
       VALUES ($1, 'insight_ready', 'BoLui', 'old', 'insight', '2026-10', now() - interval '25 hours'),
              ($1, 'insight_ready', 'BoLui', 'recent', 'insight', '2026-11', now() - interval '23 hours')`,
      [u.id],
    );
    expect((await list(u)).items.map((n) => n.body)).toEqual(['recent']);
    const start = encodeCursor({
      t: '2026-01-01T00:00:00.000000Z',
      i: '00000000-0000-0000-0000-000000000000',
    });
    expect((await list(u, `?after=${start}`)).items.map((n) => n.body)).toEqual(['old', 'recent']);
  });

  it('needs consent; never shows another user’s items, even with their cursor', async () => {
    const res = await api(app, uname('pnc')).get('/v1/me/notifications').expect(403);
    expect(res.body.error.code).toBe('CONSENT_REQUIRED');

    const a = await socialUser(app, 'pva');
    const b = await socialUser(app, 'pvb');
    const c = await socialUser(app, 'pvc');
    await runAllEvents(app, a, b);
    const ofA = await list(a, '?limit=1');
    expect(ofA.items).toHaveLength(1);
    expect(await list(c)).toEqual({ items: [], nextCursor: null });
    expect(await list(c, `?after=${ofA.nextCursor}`)).toEqual({ items: [], nextCursor: null });
    const ofB = (await list(b, `?after=${ofA.nextCursor}`)).items;
    const idsOfA = new Set((await list(a)).items.map((n) => n.id));
    expect(ofB.some((n) => idsOfA.has(n.id))).toBe(false);
  });

  it('BR-ACC-08: account deletion removes posts + photos, reactions, friendships, requests, blocks, memberships and the inbox', async () => {
    const gone = await socialUser(app, 'adg');
    const friend = await socialUser(app, 'adf');
    const other = await socialUser(app, 'ado');
    await befriend(app, gone, friend);
    const g = await groupWith(app, gone, [friend], 'Handed over');
    const g2 = await groupWith(app, other, [gone], 'Theirs');
    await api(app, gone.username).post('/v1/blocks').send({ userId: other.id }).expect(201);
    await api(app, gone.username)
      .post('/v1/friend-requests')
      .send({ username: other.username })
      .expect(403);
    await api(app, other.username).post('/v1/blocks').send({ userId: gone.id }).expect(201);
    const [paymentId] = await syncPayments(app, gone, [{}]);
    const up = await api(app, gone.username)
      .post('/v1/media/post-photo')
      .send({ contentType: 'image/jpeg', sizeBytes: 1000 })
      .expect(201);
    memoryStorage(app).simulatePut(up.body.url, { size: 1000, contentType: 'image/jpeg' });
    const postId = uuidv7();
    await api(app, gone.username)
      .post('/v1/posts')
      .send({
        id: postId,
        paymentId,
        photoKey: up.body.key,
        audience: { friends: true, groupIds: [g.id] },
      })
      .expect(201);
    // The friend's post that the deleted user reacted to keeps existing; the reaction goes.
    const [fp] = await syncPayments(app, friend, [{}]);
    const friendPost = uuidv7();
    await api(app, friend.username)
      .post('/v1/posts')
      .send({ id: friendPost, paymentId: fp, audience: { friends: true, groupIds: [] } })
      .expect(201);
    await api(app, gone.username)
      .put(`/v1/posts/${friendPost}/reaction`)
      .send({ kind: 'wow' })
      .expect(200);
    await api(app, gone.username)
      .post('/v1/join-requests')
      .send({
        code: (
          await api(app, friend.username).post('/v1/groups').send({ name: 'Pending' }).expect(201)
        ).body.code,
      })
      .expect(201);

    expect((await inbox(app, gone)).length).toBeGreaterThan(0);
    await api(app, gone.username).delete('/v1/me').expect(202);
    await app.get(AccountDeletionService).processPending();

    for (const [sql, args] of [
      ['SELECT 1 FROM posts WHERE author_id = $1', [gone.id]],
      ['SELECT 1 FROM reactions WHERE user_id = $1', [gone.id]],
      ['SELECT 1 FROM friendships WHERE user_a_id = $1 OR user_b_id = $1', [gone.id]],
      ['SELECT 1 FROM friend_requests WHERE from_user_id = $1 OR to_user_id = $1', [gone.id]],
      ['SELECT 1 FROM blocks WHERE blocker_id = $1 OR blocked_id = $1', [gone.id]],
      ['SELECT 1 FROM group_members WHERE user_id = $1', [gone.id]],
      ['SELECT 1 FROM join_requests WHERE user_id = $1', [gone.id]],
      ['SELECT 1 FROM post_audiences WHERE post_id = $1', [postId]],
      ['SELECT 1 FROM user_notifications WHERE user_id = $1', [gone.id]],
    ] as [string, string[]][]) {
      expect(await ds.query(sql, args)).toHaveLength(0);
    }
    expect(memoryStorage(app).objects.has(up.body.key)).toBe(false);
    const handed = await api(app, friend.username).get(`/v1/groups/${g.id}`).expect(200);
    expect(handed.body).toMatchObject({ ownerId: friend.id, memberCount: 1 });
    expect((await api(app, other.username).get(`/v1/groups/${g2.id}`)).body.memberCount).toBe(1);
    const fpView = await api(app, friend.username).get(`/v1/posts/${friendPost}`).expect(200);
    expect(fpView.body.reactions.wow).toBe(0);
    expect(await ds.query(`SELECT 1 FROM posts WHERE id = $1`, [friendPost])).toHaveLength(1);
  });
});
