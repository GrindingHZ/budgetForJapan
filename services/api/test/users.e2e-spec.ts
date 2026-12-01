import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { ObjectStorage, InMemoryObjectStorage } from '../src/modules/media/object-storage';
import { ClerkGateway, FakeClerkGateway } from '../src/modules/auth/clerk/clerk.gateway';
import { AccountDeletionService } from '../src/modules/users/account-deletion.service';
import { CrowdDirectoryService } from '../src/modules/suggestions/crowd-directory.service';
import { api, consentedUser, startApp, uname } from './helpers/app';
import { paymentData, upsert, uuidv7 } from './helpers/sync';

describe('Users, devices and account deletion', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterAll(async () => app.close());

  it('GET/PATCH /v1/me: display name, consent', async () => {
    const name = uname('me');
    const c = api(app, name);
    const me = await c.get('/v1/me').expect(200);
    expect(me.body).toMatchObject({
      username: name,
      needsConsent: true,
      needsUsername: false,
      status: 'active',
      currentConsentVersion: '1',
    });
    expect(me.body.friendCode).toMatch(/^[A-HJ-NP-Z2-9]{8}$/);
    const upd = await c
      .patch('/v1/me')
      .send({ displayName: '  Mei   Ling ', consentVersion: '1' })
      .expect(200);
    expect(upd.body).toMatchObject({
      displayName: 'Mei Ling',
      consentVersion: '1',
      needsConsent: false,
    });
    expect(upd.body.consentAt).not.toBeNull();
    await c.patch('/v1/me').send({ displayName: '   ' }).expect(400);
    await c
      .patch('/v1/me')
      .send({ displayName: 'x'.repeat(41) })
      .expect(400);
  });

  it('GET /v1/users/username-available', async () => {
    const taken = uname('tk');
    await api(app, taken).get('/v1/me').expect(200);
    const c = api(app, uname('av'));
    expect(
      (await c.get(`/v1/users/username-available?u=${taken.toUpperCase()}`).expect(200)).body,
    ).toEqual({ username: taken, available: false, reason: 'taken' });
    expect((await c.get('/v1/users/username-available?u=1abc').expect(200)).body).toEqual({
      username: '1abc',
      available: false,
      reason: 'invalid',
    });
    const free = uname('free');
    expect((await c.get(`/v1/users/username-available?u=${free}`).expect(200)).body).toEqual({
      username: free,
      available: true,
      reason: null,
    });
    await c.get('/v1/users/username-available').expect(400);
  });

  it('GET /v1/users/search: exact, ignoring case; hides users who blocked the caller', async () => {
    const target = uname('tgt');
    const tgt = await api(app, target).get('/v1/me').expect(200);
    const searcher = uname('srch');
    const s = await api(app, searcher).get('/v1/me').expect(200);
    const found = await api(app, searcher)
      .get(`/v1/users/search?username=${target.toUpperCase()}`)
      .expect(200);
    expect(found.body).toEqual({
      items: [{ id: tgt.body.id, username: target, displayName: target }],
      nextCursor: null,
    });
    const partial = await api(app, searcher)
      .get(`/v1/users/search?username=${target.slice(0, -1)}`)
      .expect(200);
    expect(partial.body.items).toEqual([]);

    await ds.query(`INSERT INTO blocks (blocker_id, blocked_id) VALUES ($1, $2)`, [
      tgt.body.id,
      s.body.id,
    ]);
    const hidden = await api(app, searcher).get(`/v1/users/search?username=${target}`).expect(200);
    expect(hidden.body.items).toEqual([]);
    // The blocker can still find the blocked user.
    const reverse = await api(app, target).get(`/v1/users/search?username=${searcher}`).expect(200);
    expect(reverse.body.items).toHaveLength(1);
  });

  it('GET /v1/me/friend-code holds a link, never the email', async () => {
    const res = await api(app, uname('fc')).get('/v1/me/friend-code').expect(200);
    expect(res.body.link).toBe(`bolui://friend/${res.body.friendCode}`);
  });

  it('notification settings default to on and can be turned off (BR-PSH-01)', async () => {
    const c = api(app, uname('ns'));
    const all = await c.get('/v1/me/notification-settings').expect(200);
    expect(Object.values(all.body).every((v) => v === true)).toBe(true);
    expect(Object.keys(all.body)).toHaveLength(7);
    const off = await c
      .patch('/v1/me/notification-settings')
      .send({ newPost: false, reaction: false })
      .expect(200);
    expect(off.body).toMatchObject({
      newPost: false,
      reaction: false,
      friendRequestReceived: true,
    });
    const on = await c.patch('/v1/me/notification-settings').send({ newPost: true }).expect(200);
    expect(on.body).toMatchObject({ newPost: true, reaction: false });
    await c.patch('/v1/me/notification-settings').send({ newPost: 'yes' }).expect(400);
  });

  it("PUT/DELETE /v1/devices/{deviceId}; a token moves with the phone; other users' devices are untouched", async () => {
    const a = uname('dva');
    const b = uname('dvb');
    const devA = uuidv7();
    const put = await api(app, a)
      .put(`/v1/devices/${devA}`)
      .send({ fcmToken: 'tok-1', appVersion: '7' })
      .expect(200);
    expect(put.body).toMatchObject({ deviceId: devA, pushEnabled: true, appVersion: '7' });
    expect(JSON.stringify(put.body)).not.toContain('tok-1');
    const devB = uuidv7();
    await api(app, b).put(`/v1/devices/${devB}`).send({ fcmToken: 'tok-1' }).expect(200);
    expect(await ds.query(`SELECT id FROM devices WHERE fcm_token = 'tok-1'`)).toEqual([
      { id: devB },
    ]);
    await api(app, b).put(`/v1/devices/${devB}`).send({ fcmToken: null }).expect(200);
    await api(app, a).delete(`/v1/devices/${devB}`).expect(204);
    expect(await ds.query(`SELECT 1 FROM devices WHERE id = $1`, [devB])).toHaveLength(1);
    await api(app, b).delete(`/v1/devices/${devB}`).expect(204);
    expect(await ds.query(`SELECT 1 FROM devices WHERE id = $1`, [devB])).toHaveLength(0);
    await api(app, a).put('/v1/devices/bad id!').send({}).expect(400);
  });

  it('DELETE /v1/me → 202 deleting; the job deletes everything and hands owned groups over (BR-ACC-08)', async () => {
    const owner = await consentedUser(app, 'del');
    const member = await consentedUser(app, 'mem');
    const later = await consentedUser(app, 'mem');
    // Seed social rows directly (their modules come in P5).
    const [g1] = await ds.query(
      `INSERT INTO groups (name, owner_id, code) VALUES ('Housemates', $1, 'GRP-7KQ2') RETURNING id`,
      [owner.id],
    );
    const [g2] = await ds.query(
      `INSERT INTO groups (name, owner_id, code) VALUES ('Solo', $1, 'GRP-ABCD') RETURNING id`,
      [owner.id],
    );
    await ds.query(
      `INSERT INTO group_members (group_id, user_id, joined_at) VALUES
        ($1, $2, now() - interval '10 days'), ($1, $3, now() - interval '5 days'), ($1, $4, now() - interval '1 day'),
        ($5, $2, now())`,
      [g1.id, owner.id, member.id, later.id, g2.id],
    );
    const [a, b] = [owner.id, member.id].sort();
    await ds.query(`INSERT INTO friendships (user_a_id, user_b_id) VALUES ($1, $2)`, [a, b]);
    await ds.query(`INSERT INTO friend_requests (from_user_id, to_user_id) VALUES ($1, $2)`, [
      owner.id,
      later.id,
    ]);
    const postId = uuidv7();
    await ds.query(
      `INSERT INTO posts (id, author_id, amount, type, counterparty_name, paid_on) VALUES ($1, $2, '12.50', 'spent', 'ZUS', '2026-11-30')`,
      [postId, owner.id],
    );
    await ds.query(`INSERT INTO reactions (post_id, user_id, kind) VALUES ($1, $2, 'like')`, [
      postId,
      member.id,
    ]);
    await ds.query(
      `INSERT INTO insights (user_id, month, facts, summary, summary_source) VALUES ($1, '2026-10', '[]', 's', 'template')`,
      [owner.id],
    );
    const key = `deleted shop ${Date.now()}`;
    await api(app, owner.username)
      .post('/v1/sync/push')
      .send({
        deviceId: 'device-del-1',
        changes: [
          upsert('payment', uuidv7(), paymentData({ counterpartyKey: key, categoryId: 'food' })),
        ],
      })
      .expect(200);
    const storage = app.get<ObjectStorage, InMemoryObjectStorage>(ObjectStorage);
    storage.objects.add(`posts/${owner.id}/a.jpg`);
    storage.objects.add(`posts/${member.id}/b.jpg`);

    const res = await api(app, owner.username).delete('/v1/me').expect(202);
    expect(res.body.status).toBe('deleting');
    await api(app, owner.username).get('/v1/me').expect(401);

    await app.get(AccountDeletionService).processPending();

    for (const [table, col] of [
      ['users', 'id'],
      ['payments', 'user_id'],
      ['categories', 'user_id'],
      ['posts', 'author_id'],
      ['group_members', 'user_id'],
      ['insights', 'user_id'],
      ['friend_requests', 'from_user_id'],
      ['friendships', 'user_a_id'],
      ['notification_settings', 'user_id'],
      ['devices', 'user_id'],
    ]) {
      expect(await ds.query(`SELECT 1 FROM ${table} WHERE ${col} = $1`, [owner.id])).toHaveLength(
        0,
      );
    }
    expect(
      await ds.query(`SELECT 1 FROM friendships WHERE user_b_id = $1`, [owner.id]),
    ).toHaveLength(0);
    expect(await ds.query(`SELECT 1 FROM reactions WHERE post_id = $1`, [postId])).toHaveLength(0);
    const [kept] = await ds.query(`SELECT owner_id FROM groups WHERE id = $1`, [g1.id]);
    expect(kept.owner_id).toBe(member.id);
    expect(await ds.query(`SELECT 1 FROM groups WHERE id = $1`, [g2.id])).toHaveLength(0);
    const crowd = await app.get(CrowdDirectoryService).lookup([{ key, type: 'spent' }]);
    expect(crowd.get(`spent:${key}`)?.voters).toBe(0);
    expect([...storage.objects]).toEqual([`posts/${member.id}/b.jpg`]);
    // A dev user has no Clerk account to delete.
    expect(app.get<ClerkGateway, FakeClerkGateway>(ClerkGateway).deleted).not.toContain(
      `dev_${owner.username}`,
    );
  });
});
