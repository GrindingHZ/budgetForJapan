import { INestApplication } from '@nestjs/common';
import { api, consentedUser, startApp, uname } from './helpers/app';

describe('Connection rules and security (dev mode, APP_ENV=dev, MIN_APP_VERSION=5)', () => {
  let app: INestApplication;
  beforeAll(async () => {
    ({ app } = await startApp());
  });
  afterAll(async () => app.close());

  it('TC-NET-04: X-App-Version below MIN_APP_VERSION gets 426 UPGRADE_REQUIRED', async () => {
    const res = await api(app, uname())
      .get('/v1/me')
      .set('X-App-Version', '4')
      .set('X-App-Env', 'dev')
      .expect(426);
    expect(res.body.error).toMatchObject({
      code: 'UPGRADE_REQUIRED',
      details: { minAppVersion: 5 },
    });
    await api(app, uname())
      .get('/v1/me')
      .set('X-App-Version', '5')
      .set('X-App-Env', 'dev')
      .expect(200);
  });

  it('TC-NET-04: an old app gets 426 even before auth', async () => {
    const res = await api(app).get('/v1/me').set('X-App-Version', '1').expect(426);
    expect(res.body.error.code).toBe('UPGRADE_REQUIRED');
  });

  it('TC-NET-05: an X-App-Env different from APP_ENV gets 400 WRONG_ENVIRONMENT', async () => {
    const res = await api(app, uname())
      .get('/v1/me')
      .set('X-App-Version', '9')
      .set('X-App-Env', 'staging')
      .expect(400);
    expect(res.body.error.code).toBe('WRONG_ENVIRONMENT');
    await api(app, uname()).get('/v1/me').set('X-App-Env', 'local-usb').expect(200);
  });

  it('errors use the {error:{code,message,details}} envelope; unknown routes are NOT_FOUND', async () => {
    const res = await api(app, uname()).get('/v1/nope').expect(404);
    expect(res.body).toEqual({
      error: { code: 'NOT_FOUND', message: expect.any(String), details: {} },
    });
  });

  it('ValidationPipe rejects unknown fields (forbidNonWhitelisted)', async () => {
    const res = await api(app, uname()).patch('/v1/me').send({ isAdmin: true }).expect(400);
    expect(res.body.error.code).toBe('VALIDATION_FAILED');
    expect(res.body.error.details.fields[0].field).toBe('isAdmin');
  });

  it('malformed JSON gets 400 VALIDATION_FAILED', async () => {
    const res = await api(app, uname())
      .patch('/v1/me')
      .set('Content-Type', 'application/json')
      .send('{"a":')
      .expect(400);
    expect(res.body.error.code).toBe('VALIDATION_FAILED');
  });

  it('TR-SEC-02: bodies over 1 MB get 413; sync push accepts up to 5 MB', async () => {
    const big = 'x'.repeat(1_200_000);
    const res = await api(app, uname()).patch('/v1/me').send({ displayName: big }).expect(413);
    expect(res.body.error.code).toBe('PAYLOAD_TOO_LARGE');

    const { username } = await consentedUser(app);
    const push = await api(app, username)
      .post('/v1/sync/push')
      .send({ deviceId: 'device-0001', changes: [], pad: big })
      .expect(400);
    expect(push.body.error.code).toBe('VALIDATION_FAILED');
    const tooBig = await api(app, username)
      .post('/v1/sync/push')
      .send({ deviceId: 'device-0001', changes: [], pad: 'x'.repeat(5_300_000) })
      .expect(413);
    expect(tooBig.body.error.code).toBe('PAYLOAD_TOO_LARGE');
  });

  it('helmet headers are set and CORS is off', async () => {
    const res = await api(app).get('/health').set('Origin', 'https://evil.example').expect(200);
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    expect(res.headers['access-control-allow-origin']).toBeUndefined();
    expect(res.headers['x-powered-by']).toBeUndefined();
  });

  it('TC-SEC-03: 121 requests in a minute get 429 RATE_LIMITED', async () => {
    const c = api(app, uname('rl'));
    for (let i = 0; i < 120; i++) await c.get('/v1/me').expect(200);
    const res = await c.get('/v1/me').expect(429);
    expect(res.body.error.code).toBe('RATE_LIMITED');
    // Limits are per user: another user is unaffected.
    await api(app, uname('rl')).get('/v1/me').expect(200);
  });

  it('TR-SEC-02: sync push is limited to 30 per minute', async () => {
    const { username } = await consentedUser(app, 'sp');
    const c = api(app, username);
    for (let i = 0; i < 30; i++) {
      await c.post('/v1/sync/push').send({ deviceId: 'device-0001', changes: [] }).expect(200);
    }
    const res = await c
      .post('/v1/sync/push')
      .send({ deviceId: 'device-0001', changes: [] })
      .expect(429);
    expect(res.body.error.code).toBe('RATE_LIMITED');
  });
});
