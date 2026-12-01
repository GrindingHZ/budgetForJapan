import { INestApplication } from '@nestjs/common';
import { spawnSync } from 'node:child_process';
import { resolve } from 'node:path';
import request from 'supertest';
import { Webhook } from 'svix';
import { DataSource } from 'typeorm';
import { AppConfig } from '../src/config/app-config';
import { AccountDeletionService } from '../src/modules/users/account-deletion.service';
import { api, consentedUser, startApp, testEnv, uname, WEBHOOK_SECRET } from './helpers/app';
import { makeInstanceKeys, signSessionToken } from './helpers/jwt';

const PROD_PARTY = 'my.bolui.app';
const DEV_PARTY = 'my.bolui.app.dev';

describe('Auth (Clerk mode)', () => {
  const prodKeys = makeInstanceKeys();
  const devInstanceKeys = makeInstanceKeys();
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp({
      AUTH_MODE: 'clerk',
      CLERK_JWT_KEY: prodKeys.publicPem,
      CLERK_AUTHORIZED_PARTIES: PROD_PARTY,
      APP_ENV: 'prod',
    }));
  });
  afterAll(async () => app.close());

  const me = () => request(app.getHttpServer()).get('/v1/me');

  it('TC-AUTH-01: no token, bad token and a token for another authorized party get 401', async () => {
    const none = await me().expect(401);
    expect(none.body.error.code).toBe('UNAUTHENTICATED');
    await me().set('Authorization', 'Bearer not-a-jwt').expect(401);
    const otherParty = signSessionToken(prodKeys, { sub: 'user_other_party', azp: 'com.evil.app' });
    await me().set('Authorization', `Bearer ${otherParty}`).expect(401);
    const expired = signSessionToken(prodKeys, {
      sub: 'user_x',
      azp: PROD_PARTY,
      expiresInSec: -60,
    });
    await me().set('Authorization', `Bearer ${expired}`).expect(401);
  });

  it('TC-NET-06: a token from the Clerk dev instance sent to the prod-configured API gets 401', async () => {
    const token = signSessionToken(devInstanceKeys, { sub: 'user_dev_instance', azp: DEV_PARTY });
    const res = await me().set('Authorization', `Bearer ${token}`).expect(401);
    expect(res.body.error.code).toBe('UNAUTHENTICATED');
  });

  it('a valid token signs in and creates the user lazily', async () => {
    const token = signSessionToken(prodKeys, { sub: 'user_valid_1', azp: PROD_PARTY });
    const res = await me().set('Authorization', `Bearer ${token}`).expect(200);
    expect(res.body).toMatchObject({ username: null, needsUsername: true, needsConsent: true });
  });

  it('X-Dev-User is ignored in clerk mode and dev-only routes do not exist', async () => {
    await me().set('X-Dev-User', 'meiling').expect(401);
    const res = await request(app.getHttpServer()).get('/v1/dev/users').expect(404);
    expect(res.body.error.code).toBe('NOT_FOUND');
  });

  describe('TC-AUTH-02: Clerk webhook', () => {
    const wh = new Webhook(WEBHOOK_SECRET);
    const send = (payload: object, sign = true) => {
      const body = JSON.stringify(payload);
      const id = `msg_${Math.random().toString(36).slice(2)}`;
      const ts = new Date();
      const req = request(app.getHttpServer())
        .post('/v1/webhooks/clerk')
        .set('Content-Type', 'application/json')
        .set('svix-id', id)
        .set('svix-timestamp', Math.floor(ts.getTime() / 1000).toString())
        .set('svix-signature', sign ? wh.sign(id, ts, body) : 'v1,bm90IGEgc2lnbmF0dXJl');
      return req.send(body);
    };

    it('rejects a bad signature with 400', async () => {
      const res = await send({ type: 'user.created', data: { id: 'user_bad' } }, false);
      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('VALIDATION_FAILED');
    });

    it('user.created upserts; user.deleted starts deletion; the job deletes the account', async () => {
      const clerkId = `user_wh_${Date.now()}`;
      const created = await send({
        type: 'user.created',
        data: {
          id: clerkId,
          first_name: 'Weijie',
          primary_email_address_id: 'e1',
          email_addresses: [{ id: 'e1', email_address: 'weijie+clerk_test@example.com' }],
        },
      }).expect(200);
      expect(created.body).toEqual({ result: 'upserted' });
      const [row] = await ds.query(
        `SELECT id, display_name, email, status FROM users WHERE clerk_user_id = $1`,
        [clerkId],
      );
      expect(row).toMatchObject({
        display_name: 'Weijie',
        email: 'weijie+clerk_test@example.com',
        status: 'active',
      });

      const deleted = await send({
        type: 'user.deleted',
        data: { id: clerkId, deleted: true },
      }).expect(200);
      expect(deleted.body).toEqual({ result: 'deletion_started' });
      const [after] = await ds.query(
        `SELECT status, deletion_requested_at FROM users WHERE id = $1`,
        [row.id],
      );
      expect(after.status).toBe('deleting');
      expect(after.deletion_requested_at).not.toBeNull();

      const token = signSessionToken(prodKeys, { sub: clerkId, azp: PROD_PARTY });
      await me().set('Authorization', `Bearer ${token}`).expect(401);

      await app.get(AccountDeletionService).processPending();
      const gone = await ds.query(`SELECT 1 FROM users WHERE id = $1`, [row.id]);
      expect(gone).toHaveLength(0);
    });
  });
});

describe('Auth (dev mode)', () => {
  let app: INestApplication;
  beforeAll(async () => {
    ({ app } = await startApp());
  });
  afterAll(async () => app.close());

  it('TC-AUTH-03: AUTH_MODE=dev with NODE_ENV=production is refused by the config', () => {
    expect(() => AppConfig.fromEnv(testEnv({ NODE_ENV: 'production', AUTH_MODE: 'dev' }))).toThrow(
      /AUTH_MODE=dev is not allowed/,
    );
  });

  it('TC-AUTH-03: the API process refuses to start with AUTH_MODE=dev and NODE_ENV=production', () => {
    const root = resolve(__dirname, '..');
    const result = spawnSync(
      process.execPath,
      ['-r', 'ts-node/register/transpile-only', 'src/main.ts'],
      {
        cwd: root,
        env: {
          ...process.env,
          ...testEnv({ NODE_ENV: 'production', AUTH_MODE: 'dev', PORT: '0' }),
        },
        encoding: 'utf8',
        timeout: 60_000,
      },
    );
    expect(result.status).toBe(1);
    expect(result.stderr).toContain('AUTH_MODE=dev is not allowed when NODE_ENV=production');
  });

  it('X-Dev-User resolves and auto-creates the user; dev routes exist', async () => {
    const name = uname('dev');
    const res = await api(app, name).get('/v1/me').expect(200);
    expect(res.body).toMatchObject({ username: name, displayName: name, needsConsent: true });
    const list = await api(app).get('/v1/dev/users').expect(200);
    expect(list.body.items.map((u: { username: string }) => u.username)).toContain(name);
  });

  it('a missing or invalid X-Dev-User gets 401', async () => {
    await api(app).get('/v1/me').expect(401);
    await api(app, '1bad').get('/v1/me').expect(401);
  });

  it('TC-AUTH-04: usernames ab, 1abc, a_b.c, ABC when abc is taken, and two changes in 30 days', async () => {
    const owner = uname('own');
    await api(app, owner).patch('/v1/me').send({ username: 'abc' }).expect(200);

    const user = uname('chg');
    const c = api(app, user);
    expect((await c.patch('/v1/me').send({ username: 'ab' }).expect(400)).body.error.code).toBe(
      'VALIDATION_FAILED',
    );
    expect((await c.patch('/v1/me').send({ username: '1abc' }).expect(400)).body.error.code).toBe(
      'VALIDATION_FAILED',
    );
    expect((await c.patch('/v1/me').send({ username: 'ABC' }).expect(409)).body.error.code).toBe(
      'USERNAME_TAKEN',
    );
    const first = await c.patch('/v1/me').send({ username: 'a_b.c' }).expect(200);
    expect(first.body.username).toBe('a_b.c');
    const second = await api(app, 'a_b.c')
      .patch('/v1/me')
      .send({ username: uname('again') })
      .expect(409);
    expect(second.body.error.code).toBe('USERNAME_CHANGE_TOO_SOON');
    expect(second.body.error.details.allowedAt).toBeDefined();
  });

  it('TC-AUTH-04: the old username stays reserved for 30 days', async () => {
    const old = uname('old');
    const fresh = uname('new');
    await api(app, old).patch('/v1/me').send({ username: fresh }).expect(200);
    const other = api(app, uname('oth'));
    const avail = await other
      .get(`/v1/users/username-available?u=${old.toUpperCase()}`)
      .expect(200);
    expect(avail.body).toEqual({ username: old, available: false, reason: 'taken' });
    await other.patch('/v1/me').send({ username: old }).expect(409);
  });

  it('TC-AUTH-05: sync push and pull before consent get 403 CONSENT_REQUIRED', async () => {
    const c = api(app, uname('noc'));
    const push = await c
      .post('/v1/sync/push')
      .send({ deviceId: 'device-0001', changes: [] })
      .expect(403);
    expect(push.body.error.code).toBe('CONSENT_REQUIRED');
    const pull = await c.get('/v1/sync/pull').expect(403);
    expect(pull.body.error.code).toBe('CONSENT_REQUIRED');
  });

  it('consent unlocks sync', async () => {
    const { username } = await consentedUser(app, 'con');
    const res = await api(app, username)
      .post('/v1/sync/push')
      .send({ deviceId: 'device-0001', changes: [] })
      .expect(200);
    expect(res.body).toEqual({ results: [] });
  });
});
