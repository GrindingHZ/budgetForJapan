import { INestApplication } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DataSource } from 'typeorm';
import { AppConfig } from '../src/config/app-config';
import { CleanupService } from '../src/jobs/cleanup/cleanup.service';
import { JobsModule } from '../src/jobs/jobs.module';
import { InMemoryObjectStorage, ObjectStorage } from '../src/modules/media/object-storage';
import { api, startApp, uname } from './helpers/app';
import {
  befriend,
  groupWith,
  memoryStorage,
  socialUser,
  SocialUser,
  syncPayments,
} from './helpers/social';
import { uuidv7 } from './helpers/sync';

interface Summary {
  id: string;
  avatarUrl: string | null;
}

describe('Profile photos (POST /v1/media/avatar, PUT/DELETE /v1/me/avatar)', () => {
  let app: INestApplication;
  let ds: DataSource;
  let config: AppConfig;

  beforeAll(async () => {
    ({ app, ds, config } = await startApp());
  });
  afterAll(async () => app.close());

  async function upload(
    u: SocialUser,
    file = { size: 40_000, contentType: 'image/jpeg' },
  ): Promise<string> {
    const up = await api(app, u.username)
      .post('/v1/media/avatar')
      .send({ contentType: file.contentType, sizeBytes: file.size })
      .expect(201);
    expect(up.body.key).toMatch(new RegExp(`^avatars/${u.id}/[0-9a-f-]{36}\\.(jpg|png)$`));
    memoryStorage(app).simulatePut(up.body.url, file);
    return up.body.key;
  }

  const setAvatar = (u: SocialUser, photoKey: string) =>
    api(app, u.username).put('/v1/me/avatar').send({ photoKey });

  const me = async (u: SocialUser) =>
    (await api(app, u.username).get('/v1/me').expect(200)).body as { avatarUrl: string | null };

  it('upload, save, show on /me; replace deletes the old photo; remove deletes it too', async () => {
    const u = await socialUser(app, 'av');
    expect((await me(u)).avatarUrl).toBeNull();

    const first = await upload(u);
    const saved = await setAvatar(u, first).expect(200);
    expect(saved.body.avatarUrl).toContain(first);
    expect(saved.body.avatarUrl).toContain('X-Amz-Expires=3600');
    expect((await me(u)).avatarUrl).toContain(first);
    // Saving the same key again changes nothing and keeps the object.
    await setAvatar(u, first).expect(200);
    expect(memoryStorage(app).objects.has(first)).toBe(true);

    const second = await upload(u, { size: 30_000, contentType: 'image/png' });
    expect((await setAvatar(u, second).expect(200)).body.avatarUrl).toContain(second);
    expect(memoryStorage(app).objects.has(first)).toBe(false);
    expect(memoryStorage(app).objects.has(second)).toBe(true);

    const removed = await api(app, u.username).delete('/v1/me/avatar').expect(200);
    expect(removed.body.avatarUrl).toBeNull();
    expect(memoryStorage(app).objects.has(second)).toBe(false);
    const [row] = await ds.query(`SELECT avatar_key FROM users WHERE id = $1`, [u.id]);
    expect(row.avatar_key).toBeNull();
    // Idempotent.
    await api(app, u.username).delete('/v1/me/avatar').expect(200);
  });

  it('refuses someone else’s upload, a post photo key, a missing upload, a big file or another type', async () => {
    const u = await socialUser(app, 'avr');
    const other = await socialUser(app, 'avo');
    const theirs = await upload(other);
    const stolen = await setAvatar(u, theirs).expect(400);
    expect(stolen.body.error).toMatchObject({
      code: 'VALIDATION_FAILED',
      details: { field: 'photoKey', reason: 'not_yours' },
    });

    const post = await api(app, u.username)
      .post('/v1/media/post-photo')
      .send({ contentType: 'image/jpeg', sizeBytes: 100 })
      .expect(201);
    memoryStorage(app).simulatePut(post.body.url, { size: 100, contentType: 'image/jpeg' });
    const wrongKind = await setAvatar(u, post.body.key).expect(400);
    expect(wrongKind.body.error.details).toMatchObject({ reason: 'format' });

    const notSent = await api(app, u.username)
      .post('/v1/media/avatar')
      .send({ contentType: 'image/jpeg', sizeBytes: 100 })
      .expect(201);
    const missing = await setAvatar(u, notSent.body.key).expect(400);
    expect(missing.body.error.details).toMatchObject({ reason: 'missing' });

    const tooBig = await api(app, u.username)
      .post('/v1/media/avatar')
      .send({ contentType: 'image/jpeg', sizeBytes: 6 * 1024 * 1024 })
      .expect(413);
    expect(tooBig.body.error.code).toBe('PAYLOAD_TOO_LARGE');
    // S3 cannot limit a pre-signed PUT, so HeadObject does.
    const lied = await api(app, u.username)
      .post('/v1/media/avatar')
      .send({ contentType: 'image/jpeg', sizeBytes: 100 })
      .expect(201);
    memoryStorage(app).simulatePut(lied.body.url, {
      size: 6 * 1024 * 1024,
      contentType: 'image/jpeg',
    });
    expect((await setAvatar(u, lied.body.key).expect(413)).body.error.code).toBe(
      'PAYLOAD_TOO_LARGE',
    );
    await api(app, u.username)
      .post('/v1/media/avatar')
      .send({ contentType: 'image/gif', sizeBytes: 100 })
      .expect(400);
    await setAvatar(u, '').expect(400);
    expect((await me(u)).avatarUrl).toBeNull();

    // Social routes: consent and a username first.
    const newcomer = uname('avn');
    const refused = await api(app, newcomer)
      .post('/v1/media/avatar')
      .send({ contentType: 'image/jpeg', sizeBytes: 100 })
      .expect(403);
    expect(refused.body.error.code).toBe('CONSENT_REQUIRED');
    await api(app, newcomer).delete('/v1/me/avatar').expect(403);
  });

  it('every user summary carries avatarUrl: friends, requests, search, groups, posts, reactors, leaderboard', async () => {
    const a = await socialUser(app, 'ava');
    const b = await socialUser(app, 'avb');
    const c = await socialUser(app, 'avc');
    const key = await upload(a);
    await setAvatar(a, key).expect(200);
    const hasPhoto = (s: Summary | undefined) => expect(s?.avatarUrl).toContain(key);
    const noPhoto = (s: Summary | undefined) => expect(s?.avatarUrl).toBeNull();

    // Search and a pending request (both directions).
    const found = await api(app, b.username).get(`/v1/users/search?username=${a.username}`);
    hasPhoto(found.body.items[0]);
    const req = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: c.username })
      .expect(201);
    noPhoto(req.body.user);
    const incoming = await api(app, c.username).get('/v1/friend-requests?direction=in');
    hasPhoto(incoming.body.items.find((r: { user: Summary }) => r.user.id === a.id)?.user);

    // Friends list.
    await befriend(app, a, b);
    const friends = await api(app, b.username).get('/v1/friends').expect(200);
    hasPhoto(friends.body.items[0].user);
    const theirFriends = await api(app, a.username).get('/v1/friends').expect(200);
    noPhoto(theirFriends.body.items[0].user);

    // Group members and the leaderboard.
    const g = await groupWith(app, a, [b], 'Photos');
    const group = await api(app, b.username).get(`/v1/groups/${g.id}`).expect(200);
    const members: { user: Summary }[] = group.body.members;
    hasPhoto(members.find((m) => m.user.id === a.id)?.user);
    noPhoto(members.find((m) => m.user.id === b.id)?.user);
    const board = await api(app, b.username).get(`/v1/groups/${g.id}/leaderboard`).expect(200);
    hasPhoto(board.body.entries.find((e: { user: Summary }) => e.user.id === a.id)?.user);

    // Post author (feed, one post, my posts) and who reacted.
    const [paymentId] = await syncPayments(app, a, [{}]);
    const postId = uuidv7();
    await api(app, a.username)
      .post('/v1/posts')
      .send({ id: postId, paymentId, audience: { friends: true, groupIds: [] } })
      .expect(201);
    const feed = await api(app, b.username).get('/v1/feed').expect(200);
    hasPhoto(feed.body.items[0].author);
    hasPhoto((await api(app, b.username).get(`/v1/posts/${postId}`)).body.author);
    hasPhoto((await api(app, a.username).get('/v1/me/posts')).body.items[0].author);
    await api(app, b.username).put(`/v1/posts/${postId}/reaction`).send({ kind: 'wow' });
    const bKey = await upload(b);
    await setAvatar(b, bKey).expect(200);
    const reactors = await api(app, a.username).get(`/v1/posts/${postId}/reactions`).expect(200);
    expect(reactors.body.items[0].user.avatarUrl).toContain(bKey);
  });

  it('cleanup-daily deletes avatar uploads no one uses after 24 h', async () => {
    const u = await socialUser(app, 'avc');
    const used = await upload(u);
    await setAvatar(u, used).expect(200);

    const jobs = await NestFactory.createApplicationContext(JobsModule.register(config), {
      logger: false,
    });
    const storage = jobs.get<ObjectStorage, InMemoryObjectStorage>(ObjectStorage);
    const dayAgo = new Date(Date.now() - 25 * 3_600_000);
    const orphan = `avatars/${u.id}/${uuidv7()}.jpg`;
    const fresh = `avatars/${u.id}/${uuidv7()}.jpg`;
    storage.putObject(used, { lastModified: dayAgo });
    storage.putObject(orphan, { lastModified: dayAgo });
    storage.putObject(fresh);
    const report = await jobs.get(CleanupService).run();
    expect(report.orphanAvatarsDeleted).toBe(1);
    expect([...storage.objects].filter((k) => k.startsWith('avatars/')).sort()).toEqual(
      [fresh, used].sort(),
    );
    await jobs.close();
  });
});
