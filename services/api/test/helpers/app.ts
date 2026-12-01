import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { DataSource } from 'typeorm';
import { createApp } from '../../src/bootstrap';
import { AppConfig } from '../../src/config/app-config';

export function testEnv(
  overrides: Record<string, string | undefined> = {},
): Record<string, string | undefined> {
  const url = process.env.E2E_DATABASE_URL;
  if (!url) throw new Error('E2E_DATABASE_URL not set (global setup did not run)');
  return {
    NODE_ENV: 'test',
    DATABASE_URL: url,
    APP_ENV: 'dev',
    MIN_APP_VERSION: '5',
    CROWD_HASH_SECRET: 'e2e-crowd-secret',
    LOG_LEVEL: 'silent',
    CLERK_WEBHOOK_SECRET: WEBHOOK_SECRET,
    ...overrides,
  };
}

/** A valid svix secret for tests only (base64 of a fixed string). */
export const WEBHOOK_SECRET = `whsec_${Buffer.from('bolui-e2e-webhook-secret-32-bytes!!').toString('base64')}`;

/** Starts the app with dev auth (X-Dev-User) unless `devAuth: false`, which runs Clerk auth. */
export async function startApp(
  overrides: Record<string, string | undefined> = {},
  { devAuth = true }: { devAuth?: boolean } = {},
): Promise<{
  app: INestApplication;
  config: AppConfig;
  ds: DataSource;
}> {
  const config = AppConfig.fromEnv(testEnv(overrides), { devAuth });
  const app = await createApp({ config, silent: true });
  await app.init();
  return { app, config, ds: app.get(DataSource) };
}

let counter = 0;
/** Unique, valid username per test so files and tests never collide. */
export function uname(prefix = 'u'): string {
  counter += 1;
  const rand = Math.random().toString(36).slice(2, 7);
  return `${prefix}${counter}${rand}`.slice(0, 20).toLowerCase();
}

/** Every response the tests saw, for scans such as TC-SYN-12. */
export const seenResponses: { as: string | null; path: string; body: string }[] = [];

export function api(app: INestApplication, as?: string) {
  const agent = request(app.getHttpServer());
  const wrap = (t: request.Test, path: string) => {
    if (as) t.set('X-Dev-User', as);
    void t.on('response', (res: { text?: string }) => {
      seenResponses.push({ as: as ?? null, path, body: res.text ?? '' });
    });
    return t;
  };
  return {
    get: (path: string) => wrap(agent.get(path), path),
    post: (path: string) => wrap(agent.post(path), path),
    put: (path: string) => wrap(agent.put(path), path),
    patch: (path: string) => wrap(agent.patch(path), path),
    delete: (path: string) => wrap(agent.delete(path), path),
  };
}

/** Creates a dev user and gives consent, so sync is allowed. */
export async function consentedUser(
  app: INestApplication,
  prefix = 'u',
): Promise<{ username: string; id: string }> {
  const username = uname(prefix);
  const res = await api(app, username).patch('/v1/me').send({ consentVersion: '1' }).expect(200);
  return { username, id: (res.body as { id: string }).id };
}
