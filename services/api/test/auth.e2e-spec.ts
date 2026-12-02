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
    ({ app, ds } = await startApp(
      {
        CLERK_JWT_KEY: prodKeys.publicPem,
        CLERK_AUTHORIZED_PARTIES: PROD_PARTY,
        APP_ENV: 'prod',
      },
      { devAuth: false },
    ));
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

  it('X-Dev-User is ignored and the test-only routes do not exist', async () => {
    await me().set('X-Dev-User', 'meiling').expect(401);
    const res = await request(app.getHttpServer()).post('/v1/dev/push-test').expect(404);
    expect(res.body.error.code).toBe('NOT_FOUND');
    await request(app.getHttpServer()).get('/v1/dev/users').expect(404);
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

describe('Auth without Clerk keys (local run with defaults)', () => {
  let app: INestApplication;
  beforeAll(async () => {
    ({ app } = await startApp({}, { devAuth: false }));
  });
  afterAll(async () => app.close());

  it('starts, and every authenticated route gets 401', async () => {
    await request(app.getHttpServer()).get('/health').expect(200);
    const res = await request(app.getHttpServer())
      .get('/v1/me')
      .set('Authorization', 'Bearer anything')
      .set('X-Dev-User', 'meiling')
      .expect(401);
    expect(res.body.error.code).toBe('UNAUTHENTICATED');
  });
});

describe('Production config', () => {
  it('cannot enable dev auth, and ignores AUTH_MODE', () => {
    const prodEnv = testEnv({
      NODE_ENV: 'production',
      AUTH_MODE: 'dev',
      CLERK_SECRET_KEY: 'sk_test_x',
      S3_BUCKET: 'bucket',
      S3_ENDPOINT: 'https://abcd.supabase.co/storage/v1/s3',
      AWS_ACCESS_KEY_ID: 'key-id',
      AWS_SECRET_ACCESS_KEY: 'secret',
      AWS_REGION: 'ap-southeast-1',
    });
    expect(AppConfig.fromEnv(prodEnv).devAuth).toBe(false);
    expect(() => AppConfig.fromEnv(prodEnv, { devAuth: true })).toThrow(/NODE_ENV=production/);
  });

  it('the API process fails fast when production secrets are missing', () => {
    const result = spawnSync(
      process.execPath,
      ['-r', 'ts-node/register/transpile-only', 'src/main.ts'],
      {
        cwd: resolve(__dirname, '..'),
        env: {
          PATH: process.env.PATH,
          NODE_ENV: 'production',
          DATABASE_URL: testEnv().DATABASE_URL,
        },
        encoding: 'utf8',
        timeout: 60_000,
      },
    );
    expect(result.status).toBe(1);
    for (const name of [
      'CLERK_SECRET_KEY',
      'CROWD_HASH_SECRET',
      'S3_BUCKET',
      'S3_ENDPOINT',
      'AWS_ACCESS_KEY_ID',
      'AWS_SECRET_ACCESS_KEY',
      'AWS_REGION',
    ]) {
      expect(result.stderr).toContain(name);
    }
  });
});

describe('Auth (dev auth test seam)', () => {
  let app: INestApplication;
  beforeAll(async () => {
    ({ app } = await startApp());
  });
  afterAll(async () => app.close());

  it('X-Dev-User resolves and auto-creates the user', async () => {
    const name = uname('dev');
    const res = await api(app, name).get('/v1/me').expect(200);
    expect(res.body).toMatchObject({ username: name, displayName: name, needsConsent: true });
    await api(app, name).get('/v1/dev/users').expect(404);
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
