import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { CrowdDirectoryService } from '../src/modules/suggestions/crowd-directory.service';
import { DEFAULT_CATEGORIES } from '../src/modules/categories/categories.rules';
import { api, startApp } from './helpers/app';
import { befriend, groupWith, memoryStorage, socialUser, syncPayments } from './helpers/social';
import { paymentData, upsert, uuidv7 } from './helpers/sync';

interface PullBody {
  changes: { entity: string; id: string }[];
  nextCursor: string;
  hasMore: boolean;
  fullResync: boolean;
}

describe('POST /v1/me/reset (Developer options: delete all data)', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterAll(async () => app.close());

  const count = async (sql: string, params: unknown[]): Promise<number> =>
    (await ds.query<unknown[]>(sql, params)).length;

  it('deletes every row and photo of the caller, keeps the account, leaves others alone', async () => {
    const me = await socialUser(app, 'rst', 'Henson Zein');
    const friend = await socialUser(app, 'frd', 'Mario Taning');
    const member = await socialUser(app, 'mem', 'Isaac Tan');
    const host = await socialUser(app, 'hst', 'Evan Tee');
    const stranger = await socialUser(app, 'str', 'Kevin Zaw');
    const blocked = await socialUser(app, 'blk', 'Lawrence Lee');

    // Payments of a business with a category: crowd votes exist (BR-KEY-03).
    const key = `kk super mart reset ${Date.now()}`;
    const [paymentId] = await syncPayments(app, me, [
      { counterpartyKey: key, counterpartyName: 'KK SUPER MART', categoryId: 'groceries' },
      { counterpartyKey: key, counterpartyName: 'KK SUPER MART', categoryId: 'groceries' },
    ]);
    await syncPayments(app, friend, [{ counterpartyKey: key, categoryId: 'groceries' }]);
    const catId = uuidv7();
    await api(app, me.username)
      .post('/v1/sync/push')
      .send({
        deviceId: `dev-${me.username}`,
        changes: [
          upsert('category', catId, {
            name: 'Kopi',
            type: 'spent',
            bucket: 'wants',
            countsAsIncome: false,
            canonicalId: 'food',
            colorHex: '#E5483B',
            archived: false,
            sortOrder: 20,
          }),
          upsert('plan_targets', 'plan', { needsPct: 60, wantsPct: 20, savingsPct: 20 }),
          upsert('my_account', uuidv7(), { counterpartyKey: 'tng ewallet', label: 'TNG' }),
          upsert('payment', uuidv7(), paymentData({ categoryId: catId })),
        ],
      })
      .expect(200);
    const crowd = app.get(CrowdDirectoryService);
    expect((await crowd.lookup([{ key, type: 'spent' }])).get(`spent:${key}`)?.voters).toBe(2);
    const before = await api(app, me.username).get('/v1/sync/pull').expect(200);
    const oldCursor = (before.body as PullBody).nextCursor;

    // Social: a friend, a request, a block, groups owned and joined.
    await befriend(app, me, friend);
    await api(app, me.username)
      .post('/v1/friend-requests')
      .send({ username: stranger.username })
      .expect(201);
    await ds.query(`INSERT INTO blocks (blocker_id, blocked_id) VALUES ($1, $2)`, [
      me.id,
      blocked.id,
    ]);
    const shared = await groupWith(app, me, [member], 'Sunway flat');
    const solo = await groupWith(app, me, [], 'Just me');
    const joined = await groupWith(app, host, [me], 'Monash friends');

    // A post with a photo, a reaction on it, and my reaction on someone else's post.
    const postId = uuidv7();
    await ds.query(
      `INSERT INTO posts (id, author_id, payment_id, amount, type, counterparty_name, paid_on, photo_key)
         VALUES ($1, $2, $3, '12.50', 'spent', 'ZUS', '2026-11-30', $4)`,
      [postId, me.id, paymentId, `posts/${me.id}/p.jpg`],
    );
    const theirPost = uuidv7();
    await ds.query(
      `INSERT INTO posts (id, author_id, amount, type, counterparty_name, paid_on)
         VALUES ($1, $2, '8.00', 'spent', 'Tealive', '2026-11-30')`,
      [theirPost, friend.id],
    );
    await ds.query(
      `INSERT INTO reactions (post_id, user_id, kind) VALUES ($1, $2, 'like'), ($3, $4, 'wow')`,
      [postId, friend.id, theirPost, me.id],
    );
    const storage = memoryStorage(app);
    storage.objects.add(`posts/${me.id}/p.jpg`);
    storage.objects.add(`avatars/${me.id}/a.jpg`);
    storage.objects.add(`posts/${friend.id}/f.jpg`);
    storage.objects.add(`avatars/${friend.id}/g.jpg`);
    await ds.query(`UPDATE users SET avatar_key = $2 WHERE id = $1`, [
      me.id,
      `avatars/${me.id}/a.jpg`,
    ]);
    await ds.query(
      `INSERT INTO insights (user_id, month, facts, summary, summary_source)
         VALUES ($1, '2026-10', '[]', 's', 'template')`,
      [me.id],
    );
    await ds.query(
      `INSERT INTO user_notifications (user_id, type, title, body) VALUES ($1, 'insight_ready', 'BoLui', 'x')`,
      [me.id],
    );
    await api(app, me.username)
      .patch('/v1/me/notification-settings')
      .send({ newPost: false })
      .expect(200);

    const res = await api(app, me.username).post('/v1/me/reset').expect(200);
    expect(res.body).toMatchObject({ objectsDeleted: 2, groupsTransferred: 1, groupsDeleted: 1 });
    expect(typeof res.body.resetAt).toBe('string');
    expect(res.body.me).toMatchObject({
      id: me.id,
      username: me.username,
      displayName: 'Henson Zein',
      consentVersion: '1',
      needsConsent: false,
      avatarUrl: null,
    });

    for (const [table, where] of [
      ['payments', 'user_id = $1'],
      ['posts', 'author_id = $1'],
      ['reactions', 'user_id = $1'],
      ['friendships', 'user_a_id = $1 OR user_b_id = $1'],
      ['friend_requests', 'from_user_id = $1 OR to_user_id = $1'],
      ['blocks', 'blocker_id = $1 OR blocked_id = $1'],
      ['group_members', 'user_id = $1'],
      ['groups', 'owner_id = $1'],
      ['insights', 'user_id = $1'],
      ['user_notifications', 'user_id = $1'],
      ['notification_settings', 'user_id = $1'],
      ['plan_targets', 'user_id = $1'],
      ['my_accounts', 'user_id = $1'],
    ]) {
      expect({ table, n: await count(`SELECT 1 FROM ${table} WHERE ${where}`, [me.id]) }).toEqual({
        table,
        n: 0,
      });
    }
    expect(await count(`SELECT 1 FROM reactions WHERE post_id = $1`, [postId])).toBe(0);
    // Only the defaults, untouched, are left of the categories.
    const cats: { id: string; is_default: boolean }[] = await ds.query(
      `SELECT id, is_default FROM categories WHERE user_id = $1 ORDER BY id`,
      [me.id],
    );
    expect(cats.map((c) => c.id)).toEqual(DEFAULT_CATEGORIES.map((d) => d.id).sort());
    expect(cats.every((c) => c.is_default)).toBe(true);
    expect((await crowd.lookup([{ key, type: 'spent' }])).get(`spent:${key}`)?.voters).toBe(1);
    expect([...storage.objects].filter((k) => k.includes(me.id))).toEqual([]);
    expect(storage.objects.has(`posts/${friend.id}/f.jpg`)).toBe(true);
    expect(storage.objects.has(`avatars/${friend.id}/g.jpg`)).toBe(true);

    // The account stays as it was set up.
    const after = await api(app, me.username).get('/v1/me').expect(200);
    expect(after.body).toMatchObject({
      username: me.username,
      displayName: 'Henson Zein',
      consentVersion: '1',
      avatarUrl: null,
    });
    const settings = await api(app, me.username).get('/v1/me/notification-settings').expect(200);
    expect(settings.body.newPost).toBe(true);

    // Other users keep their own data; the shared group went to its member.
    expect(await count(`SELECT 1 FROM payments WHERE user_id = $1`, [friend.id])).toBe(1);
    expect(await count(`SELECT 1 FROM posts WHERE id = $1`, [theirPost])).toBe(1);
    const [kept] = await ds.query(`SELECT owner_id FROM groups WHERE id = $1`, [shared.id]);
    expect(kept.owner_id).toBe(member.id);
    expect(await count(`SELECT 1 FROM groups WHERE id = $1`, [solo.id])).toBe(0);
    expect(await count(`SELECT 1 FROM group_members WHERE group_id = $1`, [joined.id])).toBe(1);
    const friends = await api(app, friend.username).get('/v1/friends').expect(200);
    expect(JSON.stringify(friends.body)).not.toContain(me.id);

    // Sync: a full pull holds only the default categories; an old cursor must re-pull.
    const full = (await api(app, me.username).get('/v1/sync/pull').expect(200)).body as PullBody;
    expect(full.fullResync).toBe(false);
    expect(full.changes.every((c) => c.entity === 'category')).toBe(true);
    expect(full.changes.map((c) => c.id).sort()).toEqual(
      DEFAULT_CATEGORIES.map((d) => d.id).sort(),
    );
    const stale = await api(app, me.username).get(`/v1/sync/pull?since=${oldCursor}`).expect(200);
    expect((stale.body as PullBody).fullResync).toBe(true);

    // A second reset is harmless.
    const again = await api(app, me.username).post('/v1/me/reset').expect(200);
    expect(again.body).toMatchObject({ objectsDeleted: 0, groupsTransferred: 0, groupsDeleted: 0 });
  });

  it('needs a signed-in user', async () => {
    await api(app).post('/v1/me/reset').expect(401);
  });
});
