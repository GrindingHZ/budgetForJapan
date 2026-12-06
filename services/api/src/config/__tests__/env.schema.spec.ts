import { AppConfig } from '../app-config';
import { DEFAULT_DATABASE_URL, databaseUrlFromEnv, validateEnv } from '../env.schema';

const prod = {
  NODE_ENV: 'production',
  DATABASE_URL: 'postgres://prod',
  CLERK_SECRET_KEY: 'sk_live_x',
  CROWD_HASH_SECRET: 'h'.repeat(16),
  S3_BUCKET: 'app-media-prod',
  S3_ENDPOINT: 'https://abcd.supabase.co/storage/v1/s3',
  AWS_ACCESS_KEY_ID: 'key-id',
  AWS_SECRET_ACCESS_KEY: 'secret',
  AWS_REGION: 'ap-southeast-1',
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
      runsScheduledJobs: true,
      s3: {
        bucket: 'app-media-local',
        region: 'ap-southeast-1',
        forcePathStyle: false,
        credentials: undefined,
      },
      ai: {
        provider: 'fake',
        extractModel: 'claude-haiku-5-5',
        insightModel: 'claude-opus-5-5',
        extractUserDaily: 50,
        extractGlobalDaily: 20000,
      },
    });
    expect(c.crowdHashSecret.length).toBeGreaterThanOrEqual(8);
  });

  it('production fails fast without the database, Clerk, crowd secret and storage settings', () => {
    expect(() => validateEnv({ NODE_ENV: 'production' })).toThrow(
      /DATABASE_URL[\s\S]*CLERK_SECRET_KEY[\s\S]*CROWD_HASH_SECRET[\s\S]*S3_BUCKET[\s\S]*S3_ENDPOINT[\s\S]*AWS_ACCESS_KEY_ID[\s\S]*AWS_SECRET_ACCESS_KEY[\s\S]*AWS_REGION/,
    );
    const ok = validateEnv(prod);
    expect(ok.LOG_LEVEL).toBe('info');
    expect(ok.APP_ENV).toBe('prod');
    expect(validateEnv({ ...prod, APP_ENV: 'staging' }).APP_ENV).toBe('staging');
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
      ANTHROPIC_API_KEY: 'sk-ant',
    });
    expect(c.clerk.authorizedParties).toEqual(['my.bolui.app', 'my.bolui.app.dev']);
    expect(c.clerk.jwtKey).toBe('line1\nline2');
    expect(c.s3).toEqual({
      bucket: 'app-media-prod',
      region: 'ap-southeast-1',
      endpoint: 'https://abcd.supabase.co/storage/v1/s3',
      publicEndpoint: undefined,
      forcePathStyle: true,
      credentials: { accessKeyId: 'key-id', secretAccessKey: 'secret' },
    });
    expect(c.runsScheduledJobs).toBe(true);
    expect(AppConfig.fromEnv({ NODE_ENV: 'test' }).runsScheduledJobs).toBe(false);
    expect(c.ai.provider).toBe('anthropic');
    expect(c.ai).toMatchObject({ extractModel: 'claude-haiku-5-5', ilmuApiKey: undefined });
    const ilmu = AppConfig.fromEnv({ ILMU_API_KEY: 'sk-ilmu', ANTHROPIC_API_KEY: 'sk-ant' }).ai;
    expect(ilmu).toMatchObject({
      provider: 'ilmu',
      apiKey: 'sk-ant',
      ilmuApiKey: 'sk-ilmu',
      extractModel: 'ilmu-glm-5.3-flash',
      insightModel: 'ilmu-glm-5.3',
    });
    expect(AppConfig.fromEnv({ ILMU_API_KEY: ' ' }).ai.provider).toBe('fake');
    expect(c.isProduction).toBe(true);
    const quota = AppConfig.fromEnv({ AI_EXTRACT_USER_DAILY: '5', AI_EXTRACT_GLOBAL_DAILY: '100' });
    expect(quota.ai).toMatchObject({ extractUserDaily: 5, extractGlobalDaily: 100 });
    expect(() => validateEnv({ AI_EXTRACT_USER_DAILY: '-1' })).toThrow(/AI_EXTRACT_USER_DAILY/);
  });

  it('databaseUrlFromEnv defaults outside production only', () => {
    expect(databaseUrlFromEnv({})).toBe(DEFAULT_DATABASE_URL);
    expect(databaseUrlFromEnv({ DATABASE_URL: 'postgres://x' })).toBe('postgres://x');
    expect(() => databaseUrlFromEnv({ NODE_ENV: 'production' })).toThrow(/DATABASE_URL/);
  });
});
