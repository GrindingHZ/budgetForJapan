import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { addDays } from '../src/common/time/time.rules';
import { api, startApp, uname } from './helpers/app';
import { befriend, groupWith, pushes, socialUser, travel } from './helpers/social';

describe('Friends, requests and blocks (BR-FRD, TC-FRD-*)', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterEach(() => travel(app, null));
  afterAll(async () => app.close());

  const friendsOf = async (username: string) =>
    (await api(app, username).get('/v1/friends').expect(200)).body.items.map(
      (f: { user: { username: string } }) => f.user.username,
    );

  it('TC-FRD-01: request by username (any case), accept → friends on both sides; pushes', async () => {
    const a = await socialUser(app, 'fra', 'Mei Ling');
    const b = await socialUser(app, 'frb', 'Aiman');
    const sent = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username.toUpperCase() })
      .expect(201);
    expect(sent.body).toMatchObject({
      direction: 'out',
      status: 'pending',
      user: { id: b.id, username: b.username, displayName: 'Aiman' },
    });
    expect(pushes(app).sentTo(b.token)).toEqual([
      expect.objectContaining({
        body: 'Mei Ling wants to be friends',
        data: { type: 'friend_request_received', id: sent.body.id },
      }),
    ]);
    const incoming = await api(app, b.username).get('/v1/friend-requests?direction=in').expect(200);
    expect(incoming.body.items).toEqual([
      expect.objectContaining({
        id: sent.body.id,
        direction: 'in',
        user: expect.objectContaining({ id: a.id }),
      }),
    ]);
    const out = await api(app, a.username).get('/v1/friend-requests?direction=out').expect(200);
    expect(out.body.items.map((r: { id: string }) => r.id)).toEqual([sent.body.id]);
    await api(app, a.username).get('/v1/friend-requests').expect(400);

    // Only the receiver can accept; others get 404.
    await api(app, a.username).post(`/v1/friend-requests/${sent.body.id}/accept`).expect(404);
    const accepted = await api(app, b.username)
      .post(`/v1/friend-requests/${sent.body.id}/accept`)
      .expect(200);
    expect(accepted.body).toMatchObject({ status: 'accepted', direction: 'in' });
    expect(await friendsOf(a.username)).toEqual([b.username]);
    expect(await friendsOf(b.username)).toEqual([a.username]);
    expect(pushes(app).sentTo(a.token)).toEqual([
      expect.objectContaining({
        body: 'Aiman accepted your friend request',
        data: { type: 'friend_request_accepted', id: b.id },
      }),
    ]);
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(409)
      .expect((r) => expect(r.body.error.code).toBe('ALREADY_FRIENDS'));
    await api(app, b.username).post(`/v1/friend-requests/${sent.body.id}/accept`).expect(404);
  });

  it('TC-FRD-02: request by friend code or the QR link; unknown code 404; self 400', async () => {
    const a = await socialUser(app, 'qra');
    const b = await socialUser(app, 'qrb');
    const code = (await api(app, b.username).get('/v1/me/friend-code').expect(200)).body;
    const sent = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ friendCode: code.link })
      .expect(201);
    expect(sent.body.user.id).toBe(b.id);
    await api(app, a.username).delete(`/v1/friend-requests/${sent.body.id}`).expect(204);
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ friendCode: code.friendCode.toLowerCase() })
      .expect(201);
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ friendCode: 'ZZZZZZZZ' })
      .expect(404);
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: a.username })
      .expect(400);
    await api(app, a.username).post('/v1/friend-requests').send({}).expect(400);
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username, friendCode: code.friendCode })
      .expect(400);
    // The request exists already.
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(409)
      .expect((r) => expect(r.body.error.code).toBe('REQUEST_EXISTS'));
  });

  it('TC-FRD-03: both send requests → friends at once', async () => {
    const a = await socialUser(app, 'mua');
    const b = await socialUser(app, 'mub');
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
    const second = await api(app, b.username)
      .post('/v1/friend-requests')
      .send({ username: a.username })
      .expect(201);
    expect(second.body).toMatchObject({ status: 'accepted', direction: 'in' });
    expect(await friendsOf(a.username)).toEqual([b.username]);
    expect(await friendsOf(b.username)).toEqual([a.username]);
    const pending = await api(app, a.username).get('/v1/friend-requests?direction=out').expect(200);
    expect(pending.body.items).toEqual([]);
  });

  it('TC-FRD-04: decline; resend on day 6 refused, day 8 allowed', async () => {
    const a = await socialUser(app, 'dca');
    const b = await socialUser(app, 'dcb');
    const t0 = new Date();
    const r1 = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
    const declined = await api(app, b.username)
      .post(`/v1/friend-requests/${r1.body.id}/decline`)
      .expect(200);
    expect(declined.body.status).toBe('declined');
    expect(pushes(app).sentTo(a.token)).toEqual([]); // no notice on decline

    travel(app, addDays(t0, 6));
    const refused = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(409);
    expect(refused.body.error.code).toBe('REQUEST_EXISTS');
    expect(refused.body.error.details.retryAfter).toBeDefined();

    travel(app, addDays(t0, 8));
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
  });

  it('TC-FRD-05: a request older than 30 days is expired (accept → 410, not listed)', async () => {
    const a = await socialUser(app, 'exa');
    const b = await socialUser(app, 'exb');
    const c = await socialUser(app, 'exc');
    const r1 = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
    expect(r1.body.expiresAt).toBe(
      new Date(new Date(r1.body.createdAt).getTime() + 30 * 86_400_000).toISOString(),
    );
    const r2 = await api(app, c.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
    travel(app, addDays(new Date(), 31));
    expect(
      (await api(app, b.username).get('/v1/friend-requests?direction=in').expect(200)).body.items,
    ).toEqual([]);
    const gone = await api(app, b.username)
      .post(`/v1/friend-requests/${r1.body.id}/accept`)
      .expect(410);
    expect(gone.body.error.code).toBe('REQUEST_EXPIRED');
    const [row] = await ds.query(`SELECT status FROM friend_requests WHERE id = $1`, [r1.body.id]);
    expect(row.status).toBe('expired');
    // The expired request no longer blocks a new one.
    await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(201);
    expect(r2.body.status).toBe('pending');
  });

  it('TC-FRD-06: the 501st friend → FRIEND_LIMIT_REACHED (both sides)', async () => {
    const full = await socialUser(app, 'full');
    const other = await socialUser(app, 'oth');
    const tag = uname('l').slice(0, 14);
    await ds.query(
      `INSERT INTO users (clerk_user_id, display_name, friend_code, username)
       SELECT 'dev_' || $1 || g, 'Friend ' || g, upper($1) || g, $1 || g FROM generate_series(1, 500) g`,
      [tag],
    );
    await ds.query(
      `INSERT INTO friendships (user_a_id, user_b_id)
       SELECT LEAST($1::uuid, u.id), GREATEST($1::uuid, u.id) FROM users u WHERE u.clerk_user_id LIKE 'dev_' || $2 || '%'`,
      [full.id, tag],
    );
    const mine = await api(app, full.username)
      .post('/v1/friend-requests')
      .send({ username: other.username })
      .expect(409);
    expect(mine.body.error).toMatchObject({
      code: 'FRIEND_LIMIT_REACHED',
      details: { who: 'you' },
    });
    const theirs = await api(app, other.username)
      .post('/v1/friend-requests')
      .send({ username: full.username })
      .expect(409);
    expect(theirs.body.error).toMatchObject({
      code: 'FRIEND_LIMIT_REACHED',
      details: { who: 'them' },
    });
    // Friend list pages: 20 by default, all 500 reachable by cursor.
    let cursor: string | null = null;
    let total = 0;
    do {
      const q: string = cursor ? `?limit=50&cursor=${cursor}` : '?limit=50';
      const page = await api(app, full.username).get(`/v1/friends${q}`).expect(200);
      total += page.body.items.length;
      cursor = page.body.nextCursor;
    } while (cursor);
    expect(total).toBe(500);
    await api(app, full.username).get('/v1/friends?cursor=bogus').expect(400);
  });

  it('TC-FRD-07: block hides from search, removes the friendship, refuses requests; leaderboard unchanged', async () => {
    const a = await socialUser(app, 'bla');
    const b = await socialUser(app, 'blb');
    await befriend(app, a, b);
    const group = await groupWith(app, a, [b], 'Blockers');

    const blocked = await api(app, a.username)
      .post('/v1/blocks')
      .send({ userId: b.id })
      .expect(201);
    expect(blocked.body.user.id).toBe(b.id);
    expect(await friendsOf(a.username)).toEqual([]);
    expect(await friendsOf(b.username)).toEqual([]);
    const list = await api(app, a.username).get('/v1/blocks').expect(200);
    expect(list.body.items.map((x: { user: { id: string } }) => x.user.id)).toEqual([b.id]);

    // The blocked user cannot find the blocker by username or QR, nor send a request.
    const search = await api(app, b.username)
      .get(`/v1/users/search?username=${a.username}`)
      .expect(200);
    expect(search.body.items).toEqual([]);
    await api(app, b.username)
      .post('/v1/friend-requests')
      .send({ username: a.username })
      .expect(404);
    const code = (await api(app, a.username).get('/v1/me/friend-code').expect(200)).body.friendCode;
    await api(app, b.username).post('/v1/friend-requests').send({ friendCode: code }).expect(404);
    // The blocker must unblock first.
    const own = await api(app, a.username)
      .post('/v1/friend-requests')
      .send({ username: b.username })
      .expect(403);
    expect(own.body.error.code).toBe('BLOCKED');

    // Groups stay: the leaderboard still lists both.
    const lb = await api(app, a.username).get(`/v1/groups/${group.id}/leaderboard`).expect(200);
    expect(lb.body.entries.map((e: { user: { id: string } }) => e.user.id).sort()).toEqual(
      [a.id, b.id].sort(),
    );

    await api(app, a.username).post('/v1/blocks').send({ userId: a.id }).expect(400);
    await api(app, a.username)
      .post('/v1/blocks')
      .send({ userId: '00000000-0000-4000-8000-000000000000' })
      .expect(404);
    await api(app, a.username).delete(`/v1/blocks/${b.id}`).expect(204);
    expect((await api(app, a.username).get('/v1/blocks').expect(200)).body.items).toEqual([]);
    await api(app, b.username)
      .post('/v1/friend-requests')
      .send({ username: a.username })
      .expect(201);
  });

  it('block cancels pending requests both ways; remove friend is silent and idempotent', async () => {
    const a = await socialUser(app, 'bpa');
    const b = await socialUser(app, 'bpb');
    const r = await api(app, b.username)
      .post('/v1/friend-requests')
      .send({ username: a.username })
      .expect(201);
    await api(app, a.username).post('/v1/blocks').send({ userId: b.id }).expect(201);
    const [row] = await ds.query(`SELECT status FROM friend_requests WHERE id = $1`, [r.body.id]);
    expect(row.status).toBe('cancelled');
    await api(app, a.username).delete(`/v1/blocks/${b.id}`).expect(204);

    await befriend(app, a, b);
    pushes(app).clear();
    await api(app, b.username).delete(`/v1/friends/${a.id}`).expect(204);
    await api(app, b.username).delete(`/v1/friends/${a.id}`).expect(204);
    expect(await friendsOf(a.username)).toEqual([]);
    expect(pushes(app).sentTo(a.token)).toEqual([]);
    await api(app, a.username).delete('/v1/friends/not-a-uuid').expect(400);
    await api(app, a.username).delete(`/v1/friend-requests/${r.body.id}`).expect(404);
  });

  it('social routes need consent and a username', async () => {
    const name = uname('nc');
    const res = await api(app, name).get('/v1/friends').expect(403);
    expect(res.body.error.code).toBe('CONSENT_REQUIRED');
  });
});
