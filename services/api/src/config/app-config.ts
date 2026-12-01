import { Env, validateEnv } from './env.schema';

/** Typed, validated configuration shared through DI (token: AppConfig). */
export class AppConfig {
  readonly nodeEnv: Env['NODE_ENV'];
  readonly port: number;
  readonly logLevel: Env['LOG_LEVEL'];
  readonly databaseUrl: string;
  readonly authMode: Env['AUTH_MODE'];
  readonly clerk: {
    secretKey?: string;
    jwtKey?: string;
    authorizedParties: string[];
    webhookSecret?: string;
  };
  readonly s3: {
    bucket?: string;
    region: string;
    endpoint?: string;
    publicEndpoint?: string;
    forcePathStyle: boolean;
  };
  readonly appEnv: string;
  readonly minAppVersion: number;
  readonly ai: {
    provider: Env['AI_PROVIDER'];
    apiKey?: string;
    guessModel: string;
    insightModel: string;
  };
  readonly crowdHashSecret: string;
  readonly fcmServiceAccountJson?: string;

  constructor(env: Env) {
    this.nodeEnv = env.NODE_ENV;
    this.port = env.PORT;
    this.logLevel = env.LOG_LEVEL;
    this.databaseUrl = env.DATABASE_URL;
    this.authMode = env.AUTH_MODE;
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
      forcePathStyle: env.S3_FORCE_PATH_STYLE,
    };
    this.appEnv = env.APP_ENV;
    this.minAppVersion = env.MIN_APP_VERSION;
    this.ai = {
      provider: env.AI_PROVIDER,
      apiKey: env.ANTHROPIC_API_KEY,
      guessModel: env.AI_GUESS_MODEL,
      insightModel: env.AI_INSIGHT_MODEL,
    };
    this.crowdHashSecret = env.CROWD_HASH_SECRET;
    this.fcmServiceAccountJson = env.FCM_SERVICE_ACCOUNT_JSON;
  }

  get isProduction(): boolean {
    return this.nodeEnv === 'production';
  }

  /** Dev-only routes and X-Dev-User exist only here (TR-AUT-02). */
  get isDevAuth(): boolean {
    return this.authMode === 'dev' && !this.isProduction;
  }

  static fromEnv(raw: Record<string, unknown> = process.env): AppConfig {
    return new AppConfig(validateEnv(raw));
  }
}
