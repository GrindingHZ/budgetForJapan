import { INestApplication } from '@nestjs/common';
import { api, startApp } from './helpers/app';

describe('smoke', () => {
  let app: INestApplication;
  beforeAll(async () => {
    ({ app } = await startApp());
  });
  afterAll(async () => app.close());

  it('GET /health is public and checks the DB', async () => {
    const res = await api(app).get('/health').expect(200);
    expect(res.body).toEqual({ status: 'ok', db: 'ok' });
  });

  it('GET /v1/me creates a dev user', async () => {
    const res = await api(app, 'smokeuser').get('/v1/me').expect(200);
    expect(res.body.username).toBe('smokeuser');
  });
});
