import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { addDays } from '../src/common/time/time.rules';
import { api, startApp } from './helpers/app';
import { groupWith, pushes, socialUser, SocialUser, travel } from './helpers/social';

const CODE = /^GRP-[A-HJ-NP-Z2-9]{4}$/;

describe('Groups, codes and join requests (BR-GRP, TC-GRP-*)', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterEach(() => travel(app, null));
  afterAll(async () => app.close());

  const ask = (u: SocialUser, code: string) =>
    api(app, u.username).post('/v1/join-requests').send({ code });

  it('TC-GRP-01: create a group → owner, code matches the pattern', async () => {
    const owner = await socialUser(app, 'gco', 'Mei Ling');
    const res = await api(app, owner.username)
      .post('/v1/groups')
      .send({ name: '  YTL   Hack Crew ' })
      .expect(201);
    expect(res.body).toMatchObject({
      name: 'YTL Hack Crew',
      ownerId: owner.id,
      isOwner: true,
      memberCount: 1,
      maxMembers: 10,
      pendingRequestCount: 0,
      members: [{ user: { id: owner.id, displayName: 'Mei Ling' }, isOwner: true }],
    });
    expect(res.body.code).toMatch(CODE);
    const mine = await api(app, owner.username).get('/v1/groups').expect(200);
    expect(mine.body).toEqual({
      items: [expect.objectContaining({ id: res.body.id, isOwner: true, memberCount: 1 })],
      nextCursor: null,
    });
    await api(app, owner.username).post('/v1/groups').send({ name: '   ' }).expect(400);
    await api(app, owner.username)
      .post('/v1/groups')
      .send({ name: 'x'.repeat(41) })
      .expect(400);
  });

  it('TC-GRP-02: join by code, owner approves → member; pushes to owner and requester', async () => {
    const owner = await socialUser(app, 'gjo', 'Owner');
    const kev = await socialUser(app, 'gjk', 'Kev');
    const g = await api(app, owner.username)
      .post('/v1/groups')
      .send({ name: 'Housemates' })
      .expect(201);
    const jr = await ask(kev, g.body.code.toLowerCase()).expect(201);
    expect(jr.body).toMatchObject({ groupId: g.body.id, status: 'pending', user: { id: kev.id } });
    expect(pushes(app).sentTo(owner.token)).toEqual([
      expect.objectContaining({
        body: 'Kev asked to join Housemates',
        data: { type: 'join_request', id: g.body.id },
      }),
    ]);
    await ask(kev, g.body.code)
      .expect(409)
      .expect((r) => expect(r.body.error.code).toBe('REQUEST_EXISTS'));
    // Not a member yet: the group is invisible.
    await api(app, kev.username).get(`/v1/groups/${g.body.id}`).expect(404);

    const list = await api(app, owner.username)
      .get(`/v1/groups/${g.body.id}/join-requests`)
      .expect(200);
    expect(list.body.items).toEqual([
      expect.objectContaining({ id: jr.body.id, user: expect.objectContaining({ id: kev.id }) }),
    ]);
    expect(
      (await api(app, owner.username).get(`/v1/groups/${g.body.id}`)).body.pendingRequestCount,
    ).toBe(1);

    const ok = await api(app, owner.username)
      .post(`/v1/join-requests/${jr.body.id}/approve`)
      .expect(200);
    expect(ok.body.status).toBe('approved');
    expect(pushes(app).sentTo(kev.token)).toEqual([
      expect.objectContaining({
        body: 'You joined Housemates',
        data: { type: 'join_approved', id: g.body.id },
      }),
    ]);
    const seen = await api(app, kev.username).get(`/v1/groups/${g.body.id}`).expect(200);
    expect(seen.body).toMatchObject({ memberCount: 2, isOwner: false, pendingRequestCount: null });
    await ask(kev, g.body.code)
      .expect(409)
      .expect((r) => expect(r.body.error.code).toBe('ALREADY_MEMBER'));
    await api(app, owner.username).post(`/v1/join-requests/${jr.body.id}/approve`).expect(404);
    await ask(kev, 'GRP-0000').expect(404);

    // Decline path.
    const other = await socialUser(app, 'gjx');
    const jr2 = await ask(other, g.body.code.slice(4)).expect(201);
    const no = await api(app, owner.username)
      .post(`/v1/join-requests/${jr2.body.id}/decline`)
      .expect(200);
    expect(no.body).toMatchObject({ status: 'declined', user: { id: other.id } });
    await api(app, other.username).get(`/v1/groups/${g.body.id}`).expect(404);
  });

  it('TC-GRP-03: approving an 11th member → GROUP_FULL', async () => {
    const owner = await socialUser(app, 'gfo');
    const nine: SocialUser[] = [];
    for (let i = 0; i < 9; i++) nine.push(await socialUser(app, 'gfm'));
    const g = await groupWith(app, owner, nine, 'YTL Hack Crew');
    const eleventh = await socialUser(app, 'gf11');
    const jr = await ask(eleventh, g.code).expect(201);
    const full = await api(app, owner.username)
      .post(`/v1/join-requests/${jr.body.id}/approve`)
      .expect(409);
    expect(full.body.error.code).toBe('GROUP_FULL');
    expect((await api(app, owner.username).get(`/v1/groups/${g.id}`)).body.memberCount).toBe(10);
  });

  it('TC-GRP-04: approving kev.new into a 6th group → GROUP_LIMIT_REACHED; creating a 6th too', async () => {
    const kev = await socialUser(app, 'kevnew');
    for (let i = 0; i < 4; i++) {
      const o = await socialUser(app, 'g4o');
      await groupWith(app, o, [kev], `G${i}`);
    }
    await api(app, kev.username).post('/v1/groups').send({ name: 'Fifth' }).expect(201);
    const sixth = await api(app, kev.username)
      .post('/v1/groups')
      .send({ name: 'Sixth' })
      .expect(409);
    expect(sixth.body.error.code).toBe('GROUP_LIMIT_REACHED');
    const o6 = await socialUser(app, 'g6o');
    const g6 = await api(app, o6.username).post('/v1/groups').send({ name: 'Six' }).expect(201);
    const jr = await ask(kev, g6.body.code).expect(201);
    const refused = await api(app, o6.username)
      .post(`/v1/join-requests/${jr.body.id}/approve`)
      .expect(409);
    expect(refused.body.error.code).toBe('GROUP_LIMIT_REACHED');
    expect((await api(app, kev.username).get('/v1/groups')).body.items).toHaveLength(5);
  });

  it('TC-GRP-05: approving a request on day 8 → REQUEST_EXPIRED', async () => {
    const owner = await socialUser(app, 'g5o');
    const u = await socialUser(app, 'g5u');
    const g = await api(app, owner.username).post('/v1/groups').send({ name: 'Old' }).expect(201);
    const jr = await ask(u, g.body.code).expect(201);
    expect(new Date(jr.body.expiresAt).getTime() - new Date(jr.body.createdAt).getTime()).toBe(
      7 * 86_400_000,
    );
    travel(app, addDays(new Date(), 8));
    expect(
      (await api(app, owner.username).get(`/v1/groups/${g.body.id}/join-requests`).expect(200)).body
        .items,
    ).toEqual([]);
    const gone = await api(app, owner.username)
      .post(`/v1/join-requests/${jr.body.id}/approve`)
      .expect(410);
    expect(gone.body.error.code).toBe('REQUEST_EXPIRED');
    const [row] = await ds.query(`SELECT status FROM join_requests WHERE id = $1`, [jr.body.id]);
    expect(row.status).toBe('expired');
    // A new request can be made after expiry.
    await ask(u, g.body.code).expect(201);
  });

  it('TC-GRP-06: a member cannot approve, rename, remove, make a code or list requests', async () => {
    const owner = await socialUser(app, 'g6ow');
    const member = await socialUser(app, 'g6m');
    const third = await socialUser(app, 'g6t');
    const g = await groupWith(app, owner, [member, third]);
    const outsider = await socialUser(app, 'g6x');
    const jr = await ask(outsider, g.code).expect(201);
    const as = api(app, member.username);
    for (const res of [
      await as.post(`/v1/join-requests/${jr.body.id}/approve`),
      await as.post(`/v1/join-requests/${jr.body.id}/decline`),
      await as.patch(`/v1/groups/${g.id}`).send({ name: 'Mine now' }),
      await as.delete(`/v1/groups/${g.id}/members/${third.id}`),
      await as.post(`/v1/groups/${g.id}/code`),
      await as.get(`/v1/groups/${g.id}/join-requests`),
    ]) {
      expect(res.status).toBe(403);
      expect(res.body.error.code).toBe('FORBIDDEN');
    }
    // Outsiders get 404 for everything (TR-SEC-01).
    const out = api(app, outsider.username);
    for (const res of [
      await out.get(`/v1/groups/${g.id}`),
      await out.patch(`/v1/groups/${g.id}`).send({ name: 'x' }),
      await out.post(`/v1/join-requests/${jr.body.id}/approve`),
      await out.delete(`/v1/groups/${g.id}/members/${member.id}`),
    ]) {
      expect(res.status).toBe(404);
    }
    const renamed = await api(app, owner.username)
      .patch(`/v1/groups/${g.id}`)
      .send({ name: 'Renamed' })
      .expect(200);
    expect(renamed.body.name).toBe('Renamed');
  });

  it('TC-GRP-07: owner leaves → earliest member is owner; last member leaves → group deleted', async () => {
    const owner = await socialUser(app, 'g7o');
    const first = await socialUser(app, 'g7a');
    const second = await socialUser(app, 'g7b');
    const g = await groupWith(app, owner, [first, second]);
    await api(app, owner.username).delete(`/v1/groups/${g.id}/members/${owner.id}`).expect(204);
    const after = await api(app, first.username).get(`/v1/groups/${g.id}`).expect(200);
    expect(after.body).toMatchObject({ ownerId: first.id, isOwner: true, memberCount: 2 });
    await api(app, owner.username).get(`/v1/groups/${g.id}`).expect(404);
    await api(app, second.username).delete(`/v1/groups/${g.id}/members/${second.id}`).expect(204);
    await api(app, first.username).delete(`/v1/groups/${g.id}/members/${first.id}`).expect(204);
    expect(await ds.query(`SELECT 1 FROM groups WHERE id = $1`, [g.id])).toHaveLength(0);
    // A member who left gets no notice (only removals do).
    expect((await api(app, second.username).get('/v1/me/notices').expect(200)).body.items).toEqual(
      [],
    );
  });

  it('TC-GRP-08: a new code is made → the old code is refused', async () => {
    const owner = await socialUser(app, 'g8o');
    const u = await socialUser(app, 'g8u');
    const g = await api(app, owner.username).post('/v1/groups').send({ name: 'Codes' }).expect(201);
    const fresh = await api(app, owner.username).post(`/v1/groups/${g.body.id}/code`).expect(200);
    expect(fresh.body.code).toMatch(CODE);
    expect(fresh.body.code).not.toBe(g.body.code);
    await ask(u, g.body.code).expect(404);
    await ask(u, fresh.body.code).expect(201);
  });

  it('TC-GRP-09 / BR-GRP-05: a removed member sees the notice once', async () => {
    const owner = await socialUser(app, 'g9o');
    const u = await socialUser(app, 'g9u');
    const g = await groupWith(app, owner, [u], 'Kopi Club');
    await api(app, owner.username).delete(`/v1/groups/${g.id}/members/${u.id}`).expect(204);
    await api(app, u.username).get(`/v1/groups/${g.id}`).expect(404);
    const first = await api(app, u.username).get('/v1/me/notices').expect(200);
    expect(first.body.items).toEqual([
      expect.objectContaining({
        kind: 'removed_from_group',
        groupName: 'Kopi Club',
        message: 'You were removed from Kopi Club',
      }),
    ]);
    expect((await api(app, u.username).get('/v1/me/notices').expect(200)).body.items).toEqual([]);
    await api(app, owner.username).delete(`/v1/groups/${g.id}/members/${u.id}`).expect(404);
  });

  it('BR-PSH-01: join pushes respect the toggles', async () => {
    const owner = await socialUser(app, 'gpo');
    const u = await socialUser(app, 'gpu');
    await api(app, owner.username)
      .patch('/v1/me/notification-settings')
      .send({ joinRequest: false })
      .expect(200);
    await api(app, u.username)
      .patch('/v1/me/notification-settings')
      .send({ joinApproved: false })
      .expect(200);
    const g = await api(app, owner.username).post('/v1/groups').send({ name: 'Quiet' }).expect(201);
    const jr = await ask(u, g.body.code).expect(201);
    await api(app, owner.username).post(`/v1/join-requests/${jr.body.id}/approve`).expect(200);
    expect(pushes(app).sentTo(owner.token)).toEqual([]);
    expect(pushes(app).sentTo(u.token)).toEqual([]);
  });
});
