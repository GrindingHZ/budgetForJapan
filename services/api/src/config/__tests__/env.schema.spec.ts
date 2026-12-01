import { AppConfig } from '../app-config';
import { validateEnv } from '../env.schema';

const base = { DATABASE_URL: 'postgres://x', CROWD_HASH_SECRET: 'secret-123', AUTH_MODE: 'dev' };

describe('env schema (spec 13.11)', () => {
  it('applies safe defaults', () => {
    const env = validateEnv(base);
    expect(env).toMatchObject({
      NODE_ENV: 'development',
      PORT: 3000,
      APP_ENV: 'dev',
      MIN_APP_VERSION: 1,
      AI_PROVIDER: 'fake',
      S3_FORCE_PATH_STYLE: false,
    });
  });

  it('TC-AUTH-03: refuses AUTH_MODE=dev with NODE_ENV=production', () => {
    expect(() => validateEnv({ ...base, NODE_ENV: 'production' })).toThrow(
      /AUTH_MODE=dev is not allowed/,
    );
  });

  it('clerk mode needs a key; anthropic needs an API key; missing DATABASE_URL fails', () => {
    expect(() => validateEnv({ ...base, AUTH_MODE: 'clerk' })).toThrow(/CLERK_JWT_KEY/);
    expect(() => validateEnv({ ...base, AUTH_MODE: '', CLERK_JWT_KEY: '' })).toThrow(
      /CLERK_JWT_KEY/,
    );
    expect(() => validateEnv({ ...base, AI_PROVIDER: 'anthropic' })).toThrow(/ANTHROPIC_API_KEY/);
    expect(() => validateEnv({ CROWD_HASH_SECRET: 'secret-123' })).toThrow(/DATABASE_URL/);
  });

  it('AppConfig derives typed values', () => {
    const c = AppConfig.fromEnv({
      ...base,
      AUTH_MODE: 'clerk',
      CLERK_JWT_KEY: 'line1\\nline2',
      CLERK_AUTHORIZED_PARTIES: 'my.bolui.app, my.bolui.app.dev ,',
      S3_FORCE_PATH_STYLE: 'true',
      NODE_ENV: 'production',
    });
    expect(c.clerk.authorizedParties).toEqual(['my.bolui.app', 'my.bolui.app.dev']);
    expect(c.clerk.jwtKey).toBe('line1\nline2');
    expect(c.s3.forcePathStyle).toBe(true);
    expect(c.isProduction).toBe(true);
    expect(c.isDevAuth).toBe(false);
    expect(AppConfig.fromEnv(base).isDevAuth).toBe(true);
  });
});
