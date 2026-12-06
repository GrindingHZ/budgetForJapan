import { Env, validateEnv } from './env.schema';

export const AI_EXTRACT_MODEL = 'claude-haiku-5-5';
export const AI_INSIGHT_MODEL = 'claude-opus-5-5';
/** ILMU's models for the same two jobs (ADR 0026 has the test they were picked from). */
export const ILMU_EXTRACT_MODEL = 'ilmu-glm-5.3-flash';
export const ILMU_INSIGHT_MODEL = 'ilmu-glm-5.3';

export interface AppConfigOptions {
  /**
   * Test seam for the e2e suite: `X-Dev-User` auth plus the /v1/dev routes. There is no
   * environment variable for it, and it is refused in production.
   */
  devAuth?: boolean;
}

/** Typed, validated configuration shared through DI (token: AppConfig). */
export class AppConfig {
  readonly nodeEnv: Env['NODE_ENV'];
  readonly port: number;
  readonly logLevel: Env['LOG_LEVEL'];
  readonly databaseUrl: string;
  readonly devAuth: boolean;
  readonly clerk: {
    secretKey?: string;
    jwtKey?: string;
    authorizedParties: string[];
    webhookSecret?: string;
  };
  readonly s3: {
    bucket: string;
    region: string;
    endpoint?: string;
    publicEndpoint?: string;
    forcePathStyle: boolean;
    credentials?: { accessKeyId: string; secretAccessKey: string };
  };
  readonly appEnv: string;
  readonly minAppVersion: number;
  readonly ai: {
    /** The main provider. With both keys set it is ILMU, and Claude answers what ILMU cannot. */
    provider: 'ilmu' | 'anthropic' | 'fake';
    /** ANTHROPIC_API_KEY. */
    apiKey?: string;
    ilmuApiKey?: string;
    /** The main provider's models. */
    extractModel: string;
    insightModel: string;
    /** Notifications the AI may read per voter / in total per UTC day (ADR 0025). */
    extractUserDaily: number;
    extractGlobalDaily: number;
  };
  readonly crowdHashSecret: string;

  constructor(env: Env, options: AppConfigOptions = {}) {
    this.nodeEnv = env.NODE_ENV;
    if (options.devAuth && this.isProduction) {
      throw new Error('Dev auth cannot be enabled when NODE_ENV=production');
    }
    this.devAuth = options.devAuth === true;
    this.port = env.PORT;
    this.logLevel = env.LOG_LEVEL;
    this.databaseUrl = env.DATABASE_URL;
    this.clerk = {
      secretKey: env.CLERK_SECRET_KEY,
      jwtKey: env.CLERK_JWT_KEY?.replace(/\\n/g, '\n'),
      authorizedParties: (env.CLERK_AUTHORIZED_PARTIES ?? '')
        .split(',')
        .map((s) => s.trim())
        .filter((s) => s.length > 0),
      webhookSecret: env.CLERK_WEBHOOK_SECRET,
    };
    this.s3 = {
      bucket: env.S3_BUCKET,
      region: env.AWS_REGION,
      endpoint: env.S3_ENDPOINT,
      publicEndpoint: env.S3_PUBLIC_ENDPOINT,
      // Supabase Storage and LocalStack serve buckets by path, not by subdomain.
      forcePathStyle: env.S3_ENDPOINT !== undefined,
      credentials:
        env.AWS_ACCESS_KEY_ID && env.AWS_SECRET_ACCESS_KEY
          ? { accessKeyId: env.AWS_ACCESS_KEY_ID, secretAccessKey: env.AWS_SECRET_ACCESS_KEY }
          : undefined,
    };
    this.appEnv = env.APP_ENV;
    this.minAppVersion = env.MIN_APP_VERSION;
    this.ai = {
      provider: env.ILMU_API_KEY ? 'ilmu' : env.ANTHROPIC_API_KEY ? 'anthropic' : 'fake',
      apiKey: env.ANTHROPIC_API_KEY,
      ilmuApiKey: env.ILMU_API_KEY,
      extractModel: env.ILMU_API_KEY ? ILMU_EXTRACT_MODEL : AI_EXTRACT_MODEL,
      insightModel: env.ILMU_API_KEY ? ILMU_INSIGHT_MODEL : AI_INSIGHT_MODEL,
      extractUserDaily: env.AI_EXTRACT_USER_DAILY,
      extractGlobalDaily: env.AI_EXTRACT_GLOBAL_DAILY,
    };
    this.crowdHashSecret = env.CROWD_HASH_SECRET;
  }

  get isProduction(): boolean {
    return this.nodeEnv === 'production';
  }

  /** Cron jobs run inside the API process, except under test (e2e must not fire them). */
  get runsScheduledJobs(): boolean {
    return this.nodeEnv !== 'test';
  }

  get hasClerkKey(): boolean {
    return !!this.clerk.secretKey || !!this.clerk.jwtKey;
  }

  static fromEnv(
    raw: Record<string, unknown> = process.env,
    options: AppConfigOptions = {},
  ): AppConfig {
    return new AppConfig(validateEnv(raw), options);
  }
}
