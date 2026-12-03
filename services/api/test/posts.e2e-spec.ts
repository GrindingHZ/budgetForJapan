import { INestApplication } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DataSource } from 'typeorm';
import { AppConfig } from '../src/config/app-config';
import { CleanupService } from '../src/jobs/cleanup/cleanup.service';
import { JobsModule } from '../src/jobs/jobs.module';
import {
  InMemoryObjectStorage,
  ObjectStorage,
  StorageRefusal,
} from '../src/modules/media/object-storage';
import { api, seenResponses, startApp } from './helpers/app';
import {
  allInboxText,
  befriend,
  groupWith,
  inbox,
  memoryStorage,
  socialUser,
  SocialUser,
  syncPayments,
  travel,
} from './helpers/social';
import { del, paymentData, upsert, uuidv7 } from './helpers/sync';

describe('Posts, feed and reactions (BR-PST, BR-REA, TC-PST-*, TC-REA-*)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let config: AppConfig;

  beforeAll(async () => {
    ({ app, ds, config } = await startApp());
  });
  afterEach(() => travel(app, null));
  afterAll(async () => app.close());

  const share = (
    u: SocialUser,
    paymentId: string,
    body: Record<string, unknown> = {},
    id = uuidv7(),
  ) =>
    api(app, u.username)
      .post('/v1/posts')
      .send({ id, paymentId, audience: { friends: true, groupIds: [] }, ...body });

  const feedIds = async (u: SocialUser): Promise<string[]> =>
    (await api(app, u.username).get('/v1/feed?limit=50').expect(200)).body.items.map(
      (p: { id: string }) => p.id,
    );

  async function uploadPhoto(
    u: SocialUser,
    file = { size: 200_000, contentType: 'image/jpeg' },
  ): Promise<string> {
    const up = await api(app, u.username)
      .post('/v1/media/post-photo')
      .send({ contentType: file.contentType, sizeBytes: file.size })
      .expect(201);
    memoryStorage(app).simulatePut(up.body.url, file);
    return up.body.key;
  }

  it('TC-PST-01: a post shows the exact amount, shop, category and MYT date; never raw text', async () => {
    const author = await socialUser(app, 'pa', 'Mei Ling');
    const friend = await socialUser(app, 'pf', 'Aiman');
    await befriend(app, author, friend);
    const marker = `RAWPOST-${Date.now()}`;
    const [paymentId] = await syncPayments(app, author, [
      {
        amount: '1234.50',
        counterpartyName: 'ZUS Coffee',
        categoryId: 'food',
        // 23:30 UTC on the 30th = 07:30 MYT on 1 Dec.
        paidAt: '2026-11-30T23:30:00.000Z',
        rawNotificationText: `You have SPENT RM 1234.50 AT ZUS ${marker}`,
      },
    ]);
    const id = uuidv7();
    const res = await share(author, paymentId, { caption: '  Kopi time  ' }, id).expect(201);
    expect(res.body).toMatchObject({
      id,
      isMine: true,
      paymentId,
      author: { id: author.id, displayName: 'Mei Ling' },
      amount: '1234.50',
      currency: 'MYR',
      type: 'spent',
      counterpartyName: 'ZUS Coffee',
      categoryName: 'Food',
      categoryCanonicalId: 'food',
      colorHex: '#E5483B',
      paidOn: '2026-12-01',
      caption: 'Kopi time',
      photoUrl: null,
      audience: { friends: true, groupIds: [] },
      reactions: { like: 0, wow: 0, same: 0, ouch: 0, smart: 0 },
      myReaction: null,
    });
    const seen = await api(app, friend.username).get(`/v1/posts/${id}`).expect(200);
    expect(seen.body).toMatchObject({ isMine: false, paymentId: null, audience: null });
    expect(JSON.stringify(seen.body)).not.toContain(marker);
    expect(JSON.stringify(res.body)).not.toContain(marker);
    // New post notification to the audience, not the author (spec 7.5).
    const newPosts = async (u: SocialUser) =>
      (await inbox(app, u)).filter((n) => n.type === 'new_post');
    expect(await newPosts(friend)).toEqual([
      {
        type: 'new_post',
        body: 'Mei Ling shared a payment: RM 1,234.50 at ZUS Coffee',
        target: { type: 'post', id },
      },
    ]);
    expect(await newPosts(author)).toEqual([]);
    expect(await allInboxText(app)).not.toContain(marker);

    // TR-API-02: same id + same body → 200 with the same record; a different body → 409.
    const again = await share(author, paymentId, { caption: 'Kopi time' }, id).expect(200);
    expect(again.body.id).toBe(id);
    const diff = await share(author, paymentId, { caption: 'Other' }, id).expect(409);
    expect(diff.body.error.code).toBe('ID_CONFLICT');
    const stolen = await share(friend, paymentId, {}, id).expect(409);
    expect(stolen.body.error.code).toBe('ID_CONFLICT');
  });

  it('TC-PST-02: a payment not on the server → PAYMENT_NOT_SYNCED; after sync the post is made', async () => {
    const u = await socialUser(app, 'pns');
    const paymentId = uuidv7();
    const res = await share(u, paymentId).expect(409);
    expect(res.body.error).toMatchObject({ code: 'PAYMENT_NOT_SYNCED', details: { paymentId } });
    await api(app, u.username)
      .post('/v1/sync/push')
      .send({
        deviceId: `dev-${u.username}`,
        changes: [upsert('payment', paymentId, paymentData())],
      })
      .expect(200);
    await share(u, paymentId).expect(201);
    // Someone else's payment looks the same as a missing one.
    const other = await socialUser(app, 'pno');
    expect((await share(other, paymentId).expect(409)).body.error.code).toBe('PAYMENT_NOT_SYNCED');
  });

  it('TC-PST-03: an own transfer cannot be shared; audience is required', async () => {
    const u = await socialUser(app, 'pot');
    const [own, normal] = await syncPayments(app, u, [{ ownTransfer: true }, {}]);
    const res = await share(u, own).expect(400);
    expect(res.body.error.details).toMatchObject({ reason: 'own_transfer' });
    await share(u, normal, { audience: { friends: false, groupIds: [] } }).expect(400);
    await share(u, normal, { audience: { friends: true } }).expect(400);
    // A group the author is not in is not found.
    const stranger = await socialUser(app, 'pos');
    const g = await api(app, stranger.username)
      .post('/v1/groups')
      .send({ name: 'Theirs' })
      .expect(201);
    await share(u, normal, { audience: { friends: false, groupIds: [g.body.id] } }).expect(404);
  });

  it('TC-PST-04: visibility matrix (friend / group member / non-member / after unfriend / after leaving / blocked)', async () => {
    const author = await socialUser(app, 'va');
    const friend = await socialUser(app, 'vf');
    const nonFriendGroupMember = await socialUser(app, 'vg');
    const groupMember = await socialUser(app, 'vm');
    const stranger = await socialUser(app, 'vs');
    const blocked = await socialUser(app, 'vb');
    await befriend(app, author, friend);
    await befriend(app, author, blocked);
    const g = await groupWith(app, author, [nonFriendGroupMember, groupMember, blocked], 'Vis');
    const [p1, p2] = await syncPayments(app, author, [{}, {}]);
    const friendsPost = (await share(author, p1).expect(201)).body.id;
    const groupPost = (
      await share(author, p2, { audience: { friends: false, groupIds: [g.id] } }).expect(201)
    ).body.id;

    expect(await feedIds(author)).toEqual([groupPost, friendsPost]);
    expect(await feedIds(friend)).toEqual([friendsPost]);
    expect(await feedIds(nonFriendGroupMember)).toEqual([groupPost]);
    expect(await feedIds(groupMember)).toEqual([groupPost]);
    expect(await feedIds(stranger)).toEqual([]);
    await api(app, stranger.username).get(`/v1/posts/${friendsPost}`).expect(404);
    await api(app, nonFriendGroupMember.username).get(`/v1/posts/${friendsPost}`).expect(404);

    // Blocked (either direction): neither post, though still a group member.
    expect((await feedIds(blocked)).sort()).toEqual([friendsPost, groupPost].sort());
    await api(app, blocked.username).post('/v1/blocks').send({ userId: author.id }).expect(201);
    expect(await feedIds(blocked)).toEqual([]);
    await api(app, blocked.username).get(`/v1/posts/${groupPost}`).expect(404);
    expect(await feedIds(author)).toEqual([groupPost, friendsPost]);

    // After unfriend / after leaving the group: not visible any more.
    await api(app, friend.username).delete(`/v1/friends/${author.id}`).expect(204);
    expect(await feedIds(friend)).toEqual([]);
    await api(app, groupMember.username)
      .delete(`/v1/groups/${g.id}/members/${groupMember.id}`)
      .expect(204);
    expect(await feedIds(groupMember)).toEqual([]);
    await api(app, groupMember.username).get(`/v1/posts/${groupPost}`).expect(404);
  });

  it('TC-PST-05: a post to Friends and a group shows once; the feed pages newest first', async () => {
    const author = await socialUser(app, 'da');
    const both = await socialUser(app, 'db');
    await befriend(app, author, both);
    const g = await groupWith(app, author, [both], 'Both');
    const payments = await syncPayments(app, author, [{}, {}, {}, {}, {}]);
    const ids: string[] = [];
    for (const p of payments) {
      ids.push(
        (await share(author, p, { audience: { friends: true, groupIds: [g.id] } }).expect(201)).body
          .id,
      );
    }
    expect(await feedIds(both)).toEqual([...ids].reverse());
    const seen: string[] = [];
    let cursor: string | null = null;
    do {
      const q: string = cursor ? `?limit=2&cursor=${cursor}` : '?limit=2';
      const page = await api(app, both.username).get(`/v1/feed${q}`).expect(200);
      expect(page.body.items.length).toBeLessThanOrEqual(2);
      seen.push(...page.body.items.map((p: { id: string }) => p.id));
      cursor = page.body.nextCursor;
    } while (cursor);
    expect(seen).toEqual([...ids].reverse());
    await api(app, both.username).get('/v1/feed?cursor=nope').expect(400);
    await api(app, both.username).get('/v1/feed?limit=51').expect(400);
  });

  it('GET /v1/me/posts: only my live posts, newest first, paged like the feed, with the audience', async () => {
    const me = await socialUser(app, 'mp');
    const friend = await socialUser(app, 'mpf');
    await befriend(app, me, friend);
    const g = await groupWith(app, me, [friend], 'Mine');
    // The friend's posts are in my feed but never in my posts.
    const [theirs] = await syncPayments(app, friend, [{}]);
    const theirPost = (await share(friend, theirs).expect(201)).body.id;
    const payments = await syncPayments(app, me, [{}, {}, {}, {}, {}]);
    const ids: string[] = [];
    for (const [i, p] of payments.entries()) {
      const audience = i === 0 ? { friends: false, groupIds: [g.id] } : undefined;
      const res = await share(me, p, audience ? { audience } : {}).expect(201);
      ids.push(res.body.id);
    }
    expect(await feedIds(me)).toContain(theirPost);

    const mine = async (q = '?limit=50') =>
      (await api(app, me.username).get(`/v1/me/posts${q}`).expect(200)).body as {
        items: { id: string; isMine: boolean; audience: unknown; author: { id: string } }[];
        nextCursor: string | null;
      };
    const all = await mine();
    expect(all.items.map((p) => p.id)).toEqual([...ids].reverse());
    // state=live is the default; nothing is archived yet.
    expect((await mine('?state=live&limit=50')).items).toHaveLength(ids.length);
    expect((await mine('?state=archived')).items).toEqual([]);
    await api(app, me.username).get('/v1/me/posts?state=old').expect(400);
    expect(all.nextCursor).toBeNull();
    for (const p of all.items) expect(p).toMatchObject({ isMine: true, author: { id: me.id } });
    expect(all.items.at(-1)?.audience).toEqual({ friends: false, groupIds: [g.id] });
    expect(all.items[0].audience).toEqual({ friends: true, groupIds: [] });

    // Paging: same cursor rules as the feed.
    const seen: string[] = [];
    let cursor: string | null = null;
    do {
      const page = await mine(cursor ? `?limit=2&cursor=${cursor}` : '?limit=2');
      expect(page.items.length).toBeLessThanOrEqual(2);
      seen.push(...page.items.map((p) => p.id));
      cursor = page.nextCursor;
    } while (cursor);
    expect(seen).toEqual([...ids].reverse());
    await api(app, me.username).get('/v1/me/posts?cursor=nope').expect(400);
    await api(app, me.username).get('/v1/me/posts?limit=51').expect(400);

    // A deleted post is gone; the friend's own list never shows mine.
    await api(app, me.username).delete(`/v1/posts/${ids[2]}`).expect(204);
    expect((await mine()).items.map((p) => p.id)).toEqual(
      [...ids].reverse().filter((id) => id !== ids[2]),
    );
    const friendsList = await api(app, friend.username).get('/v1/me/posts').expect(200);
    expect(friendsList.body.items.map((p: { id: string }) => p.id)).toEqual([theirPost]);
    // Without a username or consent the route is refused like the feed.
    const fresh = await api(app, 'mpnew' + String(Date.now()).slice(-6))
      .get('/v1/me/posts')
      .expect(403);
    expect(fresh.body.error.code).toBe('CONSENT_REQUIRED');
  });

  it('24-hour posts: others see a post until 24 h, then 404; the author keeps it in the archive', async () => {
    const author = await socialUser(app, 'lv', 'Lina');
    const friend = await socialUser(app, 'lvf');
    await befriend(app, author, friend);
    const g = await groupWith(app, author, [friend], 'Day');
    const [paymentId] = await syncPayments(app, author, [{ amount: '12.50' }]);
    const t0 = new Date();
    travel(app, t0);
    const postId = (
      await share(author, paymentId, { audience: { friends: true, groupIds: [g.id] } }).expect(201)
    ).body.id;
    const made = new Date(
      (await api(app, author.username).get(`/v1/posts/${postId}`)).body.createdAt,
    );
    expect(
      new Date((await api(app, author.username).get(`/v1/posts/${postId}`)).body.visibleUntil),
    ).toEqual(new Date(made.getTime() + 24 * 3_600_000));
    expect((await inbox(app, friend)).filter((n) => n.type === 'new_post')).toHaveLength(1);

    const mine = async (state: string) =>
      (
        await api(app, author.username).get(`/v1/me/posts?state=${state}`).expect(200)
      ).body.items.map((p: { id: string }) => p.id);

    // 23 h 59 min: still live for everyone.
    travel(app, new Date(made.getTime() + 24 * 3_600_000 - 60_000));
    expect(await feedIds(friend)).toEqual([postId]);
    expect(await feedIds(author)).toEqual([postId]);
    await api(app, friend.username).get(`/v1/posts/${postId}`).expect(200);
    await api(app, friend.username)
      .put(`/v1/posts/${postId}/reaction`)
      .send({ kind: 'wow' })
      .expect(200);
    expect(await mine('live')).toEqual([postId]);
    expect(await mine('archived')).toEqual([]);
    const reactionsBefore = (await inbox(app, author)).filter((n) => n.type === 'reaction');
    expect(reactionsBefore).toHaveLength(1);

    // 24 h 01 min: gone for others and out of every feed; the author still has it.
    travel(app, new Date(made.getTime() + 24 * 3_600_000 + 60_000));
    expect(await feedIds(friend)).toEqual([]);
    expect(await feedIds(author)).toEqual([]);
    await api(app, friend.username).get(`/v1/posts/${postId}`).expect(404);
    await api(app, friend.username)
      .put(`/v1/posts/${postId}/reaction`)
      .send({ kind: 'like' })
      .expect(404);
    await api(app, friend.username).delete(`/v1/posts/${postId}/reaction`).expect(404);
    expect((await inbox(app, author)).filter((n) => n.type === 'reaction')).toHaveLength(1);
    const own = await api(app, author.username).get(`/v1/posts/${postId}`).expect(200);
    expect(own.body.reactions).toMatchObject({ wow: 1 });
    const reactors = await api(app, author.username)
      .get(`/v1/posts/${postId}/reactions`)
      .expect(200);
    expect(reactors.body.items.map((r: { user: { id: string } }) => r.user.id)).toEqual([
      friend.id,
    ]);
    expect(await mine('live')).toEqual([]);
    expect(await mine('archived')).toEqual([postId]);

    // The leaderboard counts payments, not posts: unchanged after the post leaves.
    const board = await api(app, friend.username)
      .get(`/v1/groups/${g.id}/leaderboard?month=2026-11`)
      .expect(200);
    expect(
      board.body.entries.find((e: { user: { id: string } }) => e.user.id === author.id).total,
    ).toBe('12.50');

    // The author can still delete it from the archive.
    await api(app, author.username).delete(`/v1/posts/${postId}`).expect(204);
    expect(await mine('archived')).toEqual([]);
  });

  it('TC-PST-06: editing or deleting the payment later does not change the post (snapshot)', async () => {
    const u = await socialUser(app, 'sn');
    const [paymentId] = await syncPayments(app, u, [{ amount: '12.50', counterpartyName: 'Jaya' }]);
    const postId = (await share(u, paymentId).expect(201)).body.id;
    await api(app, u.username)
      .post('/v1/sync/push')
      .send({
        deviceId: `dev-${u.username}`,
        changes: [
          upsert(
            'payment',
            paymentId,
            paymentData({ amount: '99.00', counterpartyName: 'Changed', categoryId: 'shopping' }),
            new Date(Date.now() + 1000).toISOString(),
          ),
        ],
      })
      .expect(200);
    let post = await api(app, u.username).get(`/v1/posts/${postId}`).expect(200);
    expect(post.body).toMatchObject({
      amount: '12.50',
      counterpartyName: 'Jaya',
      categoryCanonicalId: 'groceries',
    });
    // Deleting the payment through sync keeps the post (the app asks the user separately).
    await api(app, u.username)
      .post('/v1/sync/push')
      .send({
        deviceId: `dev-${u.username}`,
        changes: [del('payment', paymentId, new Date(Date.now() + 2000).toISOString())],
      })
      .expect(200);
    post = await api(app, u.username).get(`/v1/posts/${postId}`).expect(200);
    expect(post.body.paymentId).toBe(paymentId);
    // Purging the tombstone nulls posts.payment_id; the snapshot stays.
    await ds.query(`DELETE FROM payments WHERE id = $1`, [paymentId]);
    post = await api(app, u.username).get(`/v1/posts/${postId}`).expect(200);
    expect(post.body).toMatchObject({ paymentId: null, amount: '12.50' });
  });

  it('TC-PST-07: 6 MB upload, a wrong type and another user’s photoKey are refused', async () => {
    const u = await socialUser(app, 'ph');
    const other = await socialUser(app, 'pho');
    const [paymentId, p2, p3, p4] = await syncPayments(app, u, [{}, {}, {}, {}]);
    const big = await api(app, u.username)
      .post('/v1/media/post-photo')
      .send({ contentType: 'image/jpeg', sizeBytes: 6 * 1024 * 1024 })
      .expect(413);
    expect(big.body.error.code).toBe('PAYLOAD_TOO_LARGE');
    await api(app, u.username)
      .post('/v1/media/post-photo')
      .send({ contentType: 'image/gif', sizeBytes: 1000 })
      .expect(400);

    const up = await api(app, u.username)
      .post('/v1/media/post-photo')
      .send({ contentType: 'image/png', sizeBytes: 1000 })
      .expect(201);
    expect(Object.keys(up.body).sort()).toEqual(['expiresAt', 'headers', 'key', 'method', 'url']);
    expect(up.body).toMatchObject({ method: 'PUT', headers: { 'Content-Type': 'image/png' } });
    expect(up.body.key).toMatch(new RegExp(`^posts/${u.id}/[0-9a-f-]{36}\\.png$`));
    expect(new Date(up.body.expiresAt).getTime() - Date.now()).toBeGreaterThan(14 * 60_000);
    const storage = memoryStorage(app);
    // The signature covers Content-Type, so storage refuses another type.
    expect(() =>
      storage.simulatePut(up.body.url, { size: 1000, contentType: 'image/jpeg' }),
    ).toThrow(StorageRefusal);
    // A key that was never uploaded, another user's key, a path.
    await share(u, paymentId, { photoKey: up.body.key }).expect(400);
    const theirs = await uploadPhoto(other);
    const notMine = await share(u, paymentId, { photoKey: theirs }).expect(400);
    expect(notMine.body.error.details).toMatchObject({ field: 'photoKey', reason: 'not_yours' });
    await share(u, paymentId, { photoKey: '../etc/passwd' }).expect(400);

    // A PUT cannot limit the size: storage takes 6 MB, HeadObject refuses it at post time.
    storage.simulatePut(up.body.url, { size: 6 * 1024 * 1024, contentType: 'image/png' });
    const tooBig = await share(u, p2, { photoKey: up.body.key }).expect(413);
    expect(tooBig.body.error.code).toBe('PAYLOAD_TOO_LARGE');
    const wrongType = `posts/${u.id}/${uuidv7()}.jpg`;
    storage.putObject(wrongType, { size: 100, contentType: 'image/png' });
    await share(u, p3, { photoKey: wrongType }).expect(400);

    // A good upload works and the feed gets a 60-minute link.
    const good = await uploadPhoto(u);
    const post = await share(u, p4, { photoKey: good }).expect(201);
    expect(post.body.photoUrl).toContain(good);
    expect(post.body.photoUrl).toContain('X-Amz-Expires=3600');
  });

  it('TC-PST-08: an expired upload URL is refused by storage', async () => {
    const u = await socialUser(app, 'pe');
    const [paymentId] = await syncPayments(app, u, [{}]);
    const up = await api(app, u.username)
      .post('/v1/media/post-photo')
      .send({ contentType: 'image/jpeg', sizeBytes: 1000 })
      .expect(201);
    const later = new Date(Date.now() + 16 * 60_000);
    let refusal: unknown;
    try {
      memoryStorage(app).simulatePut(up.body.url, { size: 1000, contentType: 'image/jpeg' }, later);
    } catch (err) {
      refusal = err;
    }
    expect(refusal).toBeInstanceOf(StorageRefusal);
    expect((refusal as StorageRefusal).code).toBe('AccessDenied');
    const missing = await share(u, paymentId, { photoKey: up.body.key }).expect(400);
    expect(missing.body.error.details).toMatchObject({ field: 'photoKey', reason: 'missing' });
  });

  it('TR-MED-02: cleanup-daily deletes photos no post uses after 24 h', async () => {
    const u = await socialUser(app, 'orph');
    const [paymentId] = await syncPayments(app, u, [{}]);
    const used = await uploadPhoto(u);
    await share(u, paymentId, { photoKey: used }).expect(201);

    const jobs = await NestFactory.createApplicationContext(JobsModule.register(config), {
      logger: false,
    });
    const storage = jobs.get<ObjectStorage, InMemoryObjectStorage>(ObjectStorage);
    const dayAgo = new Date(Date.now() - 25 * 3_600_000);
    const orphan = `posts/${u.id}/${uuidv7()}.jpg`;
    const fresh = `posts/${u.id}/${uuidv7()}.jpg`;
    storage.putObject(used, { lastModified: dayAgo });
    storage.putObject(orphan, { lastModified: dayAgo });
    storage.putObject(fresh);
    const report = await jobs.get(CleanupService).run();
    expect(report.orphanPhotosDeleted).toBe(1);
    expect([...storage.objects].sort()).toEqual([fresh, used].sort());
    await jobs.close();
  });

  it('TC-PST-09: deleting a post removes it from every feed and deletes the photo', async () => {
    const author = await socialUser(app, 'del');
    const friend = await socialUser(app, 'delf');
    await befriend(app, author, friend);
    const [paymentId] = await syncPayments(app, author, [{}]);
    const key = await uploadPhoto(author);
    const postId = (await share(author, paymentId, { photoKey: key }).expect(201)).body.id;
    expect(await feedIds(friend)).toEqual([postId]);
    await api(app, friend.username).delete(`/v1/posts/${postId}`).expect(404);
    await api(app, author.username).delete(`/v1/posts/${postId}`).expect(204);
    expect(await feedIds(friend)).toEqual([]);
    expect(await feedIds(author)).toEqual([]);
    await api(app, author.username).get(`/v1/posts/${postId}`).expect(404);
    await api(app, author.username).delete(`/v1/posts/${postId}`).expect(404);
    expect(memoryStorage(app).objects.has(key)).toBe(false);
  });

  it('TC-PST-10: a 281-character caption → 400', async () => {
    const u = await socialUser(app, 'cap');
    const [paymentId] = await syncPayments(app, u, [{}]);
    const res = await share(u, paymentId, { caption: 'x'.repeat(281) }).expect(400);
    expect(res.body.error.code).toBe('VALIDATION_FAILED');
    await share(u, paymentId, { caption: 'x'.repeat(280) }).expect(201);
  });

  it('TC-REA-01: react, change, remove → one reaction per user, counts right', async () => {
    const author = await socialUser(app, 'ra', 'Author');
    const v1 = await socialUser(app, 'rv', 'Viewer One');
    const v2 = await socialUser(app, 'rw', 'Viewer Two');
    await befriend(app, author, v1);
    await befriend(app, author, v2);
    const [paymentId] = await syncPayments(app, author, [{}]);
    const postId = (await share(author, paymentId).expect(201)).body.id;
    const put = (u: SocialUser, kind: string) =>
      api(app, u.username).put(`/v1/posts/${postId}/reaction`).send({ kind });

    expect((await put(v1, 'like').expect(200)).body).toEqual({
      postId,
      reactions: { like: 1, wow: 0, same: 0, ouch: 0, smart: 0 },
      myReaction: 'like',
    });
    await put(v2, 'like').expect(200);
    const changed = await put(v1, 'wow').expect(200);
    expect(changed.body.reactions).toMatchObject({ like: 1, wow: 1 });
    expect((await put(v1, 'wow').expect(200)).body.reactions).toMatchObject({ like: 1, wow: 1 });
    await put(v1, 'meh').expect(400);
    const feed = await api(app, v2.username).get('/v1/feed').expect(200);
    expect(feed.body.items[0]).toMatchObject({
      id: postId,
      reactions: { like: 1, wow: 1 },
      myReaction: 'like',
    });
    const removed = await api(app, v1.username).delete(`/v1/posts/${postId}/reaction`).expect(200);
    expect(removed.body).toMatchObject({ myReaction: null, reactions: { like: 1, wow: 0 } });
    await api(app, v1.username).delete(`/v1/posts/${postId}/reaction`).expect(200);
    const who = await api(app, author.username).get(`/v1/posts/${postId}/reactions`).expect(200);
    expect(who.body.items).toEqual([
      expect.objectContaining({ user: expect.objectContaining({ id: v2.id }), kind: 'like' }),
    ]);
    // A stranger cannot react to a post they cannot see.
    const stranger = await socialUser(app, 'rs');
    await put(stranger, 'like').expect(404);
  });

  it('BR-FRD-04: reactions of a blocked user are not counted for the blocker', async () => {
    const author = await socialUser(app, 'rba');
    const x = await socialUser(app, 'rbx');
    const y = await socialUser(app, 'rby');
    const g = await groupWith(app, author, [x, y], 'Reactors');
    const [paymentId] = await syncPayments(app, author, [{}]);
    const postId = (
      await share(author, paymentId, { audience: { friends: false, groupIds: [g.id] } }).expect(201)
    ).body.id;
    await api(app, x.username)
      .put(`/v1/posts/${postId}/reaction`)
      .send({ kind: 'ouch' })
      .expect(200);
    await api(app, y.username).post('/v1/blocks').send({ userId: x.id }).expect(201);
    const seenByY = await api(app, y.username).get(`/v1/posts/${postId}`).expect(200);
    expect(seenByY.body.reactions.ouch).toBe(0);
    const seenByAuthor = await api(app, author.username).get(`/v1/posts/${postId}`).expect(200);
    expect(seenByAuthor.body.reactions.ouch).toBe(1);
  });

  it('TC-REA-02: a non-author asking who reacted is refused', async () => {
    const author = await socialUser(app, 'rqa');
    const v = await socialUser(app, 'rqv');
    await befriend(app, author, v);
    const [paymentId] = await syncPayments(app, author, [{}]);
    const postId = (await share(author, paymentId).expect(201)).body.id;
    const res = await api(app, v.username).get(`/v1/posts/${postId}/reactions`).expect(403);
    expect(res.body.error.code).toBe('FORBIDDEN');
    const stranger = await socialUser(app, 'rqs');
    await api(app, stranger.username).get(`/v1/posts/${postId}/reactions`).expect(404);
  });

  it('TC-PSH-02: 5 reactions in 2 minutes → one notification; after 10 minutes another', async () => {
    const author = await socialUser(app, 'tha', 'Author');
    const viewers: SocialUser[] = [];
    for (let i = 0; i < 5; i++) {
      const v = await socialUser(app, 'thv', `Viewer ${i}`);
      await befriend(app, author, v);
      viewers.push(v);
    }
    const [paymentId] = await syncPayments(app, author, [{}]);
    const postId = (await share(author, paymentId).expect(201)).body.id;
    const reactions = async () => (await inbox(app, author)).filter((n) => n.type === 'reaction');
    const t0 = new Date();
    for (let i = 0; i < 5; i++) {
      travel(app, new Date(t0.getTime() + i * 25_000));
      await api(app, viewers[i].username)
        .put(`/v1/posts/${postId}/reaction`)
        .send({ kind: 'same' })
        .expect(200);
    }
    expect(await reactions()).toEqual([
      {
        type: 'reaction',
        body: 'Viewer 0 reacted to your post',
        target: { type: 'post', id: postId },
      },
    ]);
    travel(app, new Date(t0.getTime() + 11 * 60_000));
    await api(app, viewers[0].username)
      .put(`/v1/posts/${postId}/reaction`)
      .send({ kind: 'smart' })
      .expect(200);
    const sent = await reactions();
    expect(sent).toHaveLength(2);
    expect(sent[1].body).toBe('Viewer 0 and 4 others reacted to your post');
  });

  it('TC-SEC-01: another user’s post by id is 404 for read, delete and reactions', async () => {
    const a = await socialUser(app, 'seca');
    const b = await socialUser(app, 'secb');
    const [paymentId] = await syncPayments(app, b, [{}]);
    const postId = (await share(b, paymentId).expect(201)).body.id;
    for (const res of [
      await api(app, a.username).get(`/v1/posts/${postId}`),
      await api(app, a.username).delete(`/v1/posts/${postId}`),
      await api(app, a.username).put(`/v1/posts/${postId}/reaction`).send({ kind: 'like' }),
      await api(app, a.username).delete(`/v1/posts/${postId}/reaction`),
      await api(app, a.username).get(`/v1/posts/${postId}/reactions`),
    ]) {
      expect(res.status).toBe(404);
      expect(res.body.error.code).toBe('NOT_FOUND');
    }
  });

  it('TC-PERF-03 (local): the feed with many posts answers fast (p95 < 300 ms)', async () => {
    const viewer = await socialUser(app, 'perfv');
    const authors: SocialUser[] = [];
    for (let i = 0; i < 5; i++) {
      const a = await socialUser(app, 'perfa');
      await befriend(app, viewer, a);
      authors.push(a);
    }
    const g = await groupWith(app, authors[0], [viewer, authors[1]], 'Perf');
    // 10x the seed scale: 2,000 posts by friends, groups and strangers.
    await ds.query(
      `INSERT INTO posts (id, author_id, amount, type, counterparty_name, paid_on, created_at)
       SELECT gen_random_uuid(), (ARRAY[$1, $2, $3, $4, $5]::uuid[])[1 + (g % 5)], '10.00', 'spent',
              'Shop ' || g, '2026-11-01', now() - (g || ' minutes')::interval
         FROM generate_series(1, 2000) g`,
      authors.map((a) => a.id),
    );
    await ds.query(
      `INSERT INTO post_audiences (post_id, audience, group_id)
       SELECT p.id, x.aud, CASE WHEN x.aud = 'group' THEN $2::uuid END
         FROM posts p
         CROSS JOIN LATERAL (SELECT CASE WHEN substring(p.counterparty_name from 6)::int % 2 = 0
                                    THEN 'friends' ELSE 'group' END AS aud) x
        WHERE p.counterparty_name LIKE 'Shop %' AND p.author_id = ANY($1::uuid[])
          AND NOT EXISTS (SELECT 1 FROM post_audiences y WHERE y.post_id = p.id)`,
      [authors.map((a) => a.id), g.id],
    );
    const times: number[] = [];
    for (let i = 0; i < 20; i++) {
      const t = Date.now();
      await api(app, viewer.username).get('/v1/feed?limit=20').expect(200);
      times.push(Date.now() - t);
    }
    times.sort((x, y) => x - y);
    expect(times[Math.floor(times.length * 0.95) - 1]).toBeLessThan(300);
  });

  it('TC-SYN-12 (social): raw notification text appears in no social response and no push', async () => {
    const owner = await socialUser(app, 'rawo');
    const friend = await socialUser(app, 'rawf');
    await befriend(app, owner, friend);
    const g = await groupWith(app, owner, [friend], 'Raw');
    const marker = `RAWSOCIAL-${Date.now()}`;
    const [paymentId] = await syncPayments(app, owner, [
      { rawNotificationText: `SPENT RM 1.00 ${marker}`, counterpartyName: 'Kedai' },
    ]);
    const postId = (
      await share(owner, paymentId, { audience: { friends: true, groupIds: [g.id] } }).expect(201)
    ).body.id;
    await api(app, friend.username).get('/v1/feed').expect(200);
    await api(app, friend.username).get(`/v1/posts/${postId}`).expect(200);
    await api(app, friend.username)
      .put(`/v1/posts/${postId}/reaction`)
      .send({ kind: 'like' })
      .expect(200);
    await api(app, owner.username).get(`/v1/posts/${postId}/reactions`).expect(200);
    await api(app, owner.username).get('/v1/feed').expect(200);
    await api(app, friend.username).get(`/v1/groups/${g.id}/leaderboard`).expect(200);
    await api(app, friend.username).get(`/v1/groups/${g.id}`).expect(200);
    await api(app, friend.username).get('/v1/friends').expect(200);
    const socialPaths =
      /^\/v1\/(feed|posts|groups|friends|friend-requests|blocks|join-requests|media|me\/notices)/;
    const leaks = seenResponses.filter((r) => socialPaths.test(r.path) && r.body.includes(marker));
    expect(leaks).toEqual([]);
    expect(await allInboxText(app)).not.toContain(marker);
  });
});
