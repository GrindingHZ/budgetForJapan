import { AppConfig } from '../app-config';
import { DEFAULT_DATABASE_URL, databaseUrlFromEnv, validateEnv } from '../env.schema';

const prod = {
  NODE_ENV: 'production',
  DATABASE_URL: 'postgres://prod',
  CLERK_SECRET_KEY: 'sk_live_x',
  CROWD_HASH_SECRET: 'h'.repeat(16),
  S3_BUCKET: 'app-media-prod',
};

describe('env schema', () => {
  it('starts with an empty environment outside production', () => {
    const c = AppConfig.fromEnv({});
    expect(c).toMatchObject({
      nodeEnv: 'development',
      port: 3000,
      logLevel: 'debug',
      databaseUrl: DEFAULT_DATABASE_URL,
      appEnv: 'dev',
      minAppVersion: 1,
      devAuth: false,
      hasClerkKey: false,
      s3: { bucket: 'app-media-local', region: 'ap-southeast-5', forcePathStyle: false },
      ai: { provider: 'fake', guessModel: 'claude-haiku-5-5', insightModel: 'claude-opus-5-5' },
    });
    expect(c.crowdHashSecret.length).toBeGreaterThanOrEqual(8);
  });

  it('production fails fast without DATABASE_URL, a Clerk key, CROWD_HASH_SECRET or S3_BUCKET', () => {
    expect(() => validateEnv({ NODE_ENV: 'production' })).toThrow(
      /DATABASE_URL[\s\S]*CLERK_SECRET_KEY[\s\S]*CROWD_HASH_SECRET[\s\S]*S3_BUCKET/,
    );
    const ok = validateEnv(prod);
    expect(ok.LOG_LEVEL).toBe('info');
    const { CLERK_SECRET_KEY: _unused, ...jwtOnly } = prod;
    expect(() => validateEnv({ ...jwtOnly, CLERK_JWT_KEY: 'pem' })).not.toThrow();
    expect(() => validateEnv({ ...prod, CROWD_HASH_SECRET: 'short' })).toThrow(/8 characters/);
  });

  it('production cannot enable dev auth; AUTH_MODE is ignored', () => {
    expect(AppConfig.fromEnv({ ...prod, AUTH_MODE: 'dev' }).devAuth).toBe(false);
    expect(() => AppConfig.fromEnv(prod, { devAuth: true })).toThrow(/NODE_ENV=production/);
    expect(AppConfig.fromEnv({ AUTH_MODE: 'dev' }).devAuth).toBe(false);
    expect(AppConfig.fromEnv({}, { devAuth: true }).devAuth).toBe(true);
  });

  it('AppConfig derives typed values', () => {
    const c = AppConfig.fromEnv({
      ...prod,
      CLERK_JWT_KEY: 'line1\\nline2',
      CLERK_AUTHORIZED_PARTIES: 'my.bolui.app, my.bolui.app.dev ,',
      S3_ENDPOINT: 'http://localstack:4566',
      ANTHROPIC_API_KEY: 'sk-ant',
    });
    expect(c.clerk.authorizedParties).toEqual(['my.bolui.app', 'my.bolui.app.dev']);
    expect(c.clerk.jwtKey).toBe('line1\nline2');
    expect(c.s3.forcePathStyle).toBe(true);
    expect(c.ai.provider).toBe('anthropic');
    expect(c.isProduction).toBe(true);
  });

  it('databaseUrlFromEnv defaults outside production only', () => {
    expect(databaseUrlFromEnv({})).toBe(DEFAULT_DATABASE_URL);
    expect(databaseUrlFromEnv({ DATABASE_URL: 'postgres://x' })).toBe('postgres://x');
    expect(() => databaseUrlFromEnv({ NODE_ENV: 'production' })).toThrow(/DATABASE_URL/);
  });
});
