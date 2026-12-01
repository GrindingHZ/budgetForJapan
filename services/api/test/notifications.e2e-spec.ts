import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { NotificationsService } from '../src/modules/notifications/notifications.service';
import { AccountDeletionService } from '../src/modules/users/account-deletion.service';
import { api, startApp } from './helpers/app';
import {
  befriend,
  groupWith,
  memoryStorage,
  pushes,
  socialUser,
  SocialUser,
  syncPayments,
} from './helpers/social';
import { uuidv7 } from './helpers/sync';

/** Every 7.5 push event in one flow: who receives what (TC-PSH-01). */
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

describe('Push notifications (spec 7.5, TC-PSH-*)', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterAll(async () => app.close());

  it('TC-PSH-01: each event reaches the right receivers with {type, id} data', async () => {
    const a = await socialUser(app, 'psa', 'Ana');
    const b = await socialUser(app, 'psb', 'Ben');
    const ids = await runAllEvents(app, a, b);
    const toA = pushes(app)
      .sentTo(a.token)
      .map((m) => [m.data.type, m.body]);
    const toB = pushes(app)
      .sentTo(b.token)
      .map((m) => [m.data.type, m.body]);
    expect(toA).toEqual([
      ['friend_request_accepted', 'Ben accepted your friend request'],
      ['join_request', 'Ben asked to join Pushers'],
      ['reaction', 'Ben reacted to your post'],
      ['insight_ready', 'Your November 2026 summary is ready'],
    ]);
    expect(toB).toEqual([
      ['friend_request_received', 'Ana wants to be friends'],
      ['join_approved', 'You joined Pushers'],
      ['new_post', 'Ana shared a payment: RM 12.50 at ZUS'],
      ['insight_ready', 'Your November 2026 summary is ready'],
    ]);
    const data = pushes(app)
      .sent.filter((m) => m.token === a.token || m.token === b.token)
      .map((m) => m.data);
    expect(data).toEqual(
      expect.arrayContaining([
        { type: 'friend_request_received', id: ids.requestId },
        { type: 'join_request', id: ids.groupId },
        { type: 'new_post', id: ids.postId },
        { type: 'reaction', id: ids.postId },
        { type: 'insight_ready', id: '2026-11' },
      ]),
    );
  });

  it('TC-PSH-01 / BR-PSH-01: with every toggle off, nobody gets a push', async () => {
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
    expect(pushes(app).sentTo(a.token)).toEqual([]);
    expect(pushes(app).sentTo(b.token)).toEqual([]);
  });

  it('TC-PSH-03: a token FCM reports as invalid is removed', async () => {
    const a = await socialUser(app, 'pia');
    const b = await socialUser(app, 'pib');
    pushes(app).invalidTokens.add(b.token);
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
    pushes(app).invalidTokens.delete(b.token);
    const [row] = await ds.query(`SELECT fcm_token FROM devices WHERE id = $1`, [
      `dev-${b.username}`,
    ]);
    expect(row.fcm_token).toBeNull();
    const dev = await api(app, b.username)
      .put(`/v1/devices/dev-${b.username}`)
      .send({})
      .expect(200);
    expect(dev.body.pushEnabled).toBe(false);
  });

  it('sync data message and dev push-test', async () => {
    const a = await socialUser(app, 'pds');
    expect(await app.get(NotificationsService).sendSync([a.id])).toBe(1);
    expect(pushes(app).sentTo(a.token)).toEqual([{ token: a.token, data: { type: 'sync' } }]);
    const res = await api(app, a.username).post('/v1/dev/push-test').expect(200);
    expect(res.body).toEqual({ devices: 1, pushEnabled: false });
    expect(pushes(app).sentTo(a.token)[1]).toMatchObject({ data: { type: 'test' } });
  });

  it('BR-ACC-08: account deletion removes posts + photos, reactions, friendships, requests, blocks and memberships', async () => {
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
    memoryStorage(app).simulateUpload(up.body.fields, { size: 1000, contentType: 'image/jpeg' });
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
