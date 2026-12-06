import { z } from 'zod';

export const DEFAULT_DATABASE_URL = 'postgres://bolui:bolui@localhost:5433/bolui';
export const DEFAULT_S3_BUCKET = 'app-media-local';
const DEV_AWS_REGION = 'ap-southeast-1';
const DEV_CROWD_HASH_SECRET = 'dev-only-crowd-hash-secret';

const emptyToUndefined = (v: unknown): unknown =>
  typeof v === 'string' && v.trim() === '' ? undefined : v;

const optionalString = z.preprocess(emptyToUndefined, z.string().optional());

/** Unknown variables are ignored. Everything has a local default; production must set secrets. */
export const envSchema = z
  .object({
    NODE_ENV: z.preprocess(
      emptyToUndefined,
      z.enum(['development', 'test', 'production']).default('development'),
    ),
    PORT: z.preprocess(emptyToUndefined, z.coerce.number().int().min(1).max(65535).default(3000)),
    LOG_LEVEL: z.preprocess(
      emptyToUndefined,
      z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).optional(),
    ),
    DATABASE_URL: optionalString,
    CLERK_SECRET_KEY: optionalString,
    CLERK_JWT_KEY: optionalString,
    CLERK_AUTHORIZED_PARTIES: optionalString,
    CLERK_WEBHOOK_SECRET: optionalString,
    S3_BUCKET: optionalString,
    S3_ENDPOINT: optionalString,
    S3_PUBLIC_ENDPOINT: optionalString,
    AWS_REGION: optionalString,
    AWS_ACCESS_KEY_ID: optionalString,
    AWS_SECRET_ACCESS_KEY: optionalString,
    APP_ENV: optionalString,
    MIN_APP_VERSION: z.preprocess(emptyToUndefined, z.coerce.number().int().min(0).default(1)),
    ANTHROPIC_API_KEY: optionalString,
    // ILMU is the main AI provider when set; Claude (ANTHROPIC_API_KEY) is then the fallback.
    ILMU_API_KEY: optionalString,
    // ADR 0025: notifications the AI reads per voter and in total per UTC day.
    AI_EXTRACT_USER_DAILY: z.preprocess(
      emptyToUndefined,
      z.coerce.number().int().min(0).default(50),
    ),
    AI_EXTRACT_GLOBAL_DAILY: z.preprocess(
      emptyToUndefined,
      z.coerce.number().int().min(0).default(20000),
    ),
    CROWD_HASH_SECRET: z.preprocess(
      emptyToUndefined,
      z.string().min(8, 'CROWD_HASH_SECRET must be at least 8 characters').optional(),
    ),
  })
  .superRefine((env, ctx) => {
    if (env.NODE_ENV !== 'production') return;
    const need = (path: string, ok: boolean, message = 'is required in production') => {
      if (!ok) ctx.addIssue({ code: 'custom', path: [path], message });
    };
    need('DATABASE_URL', !!env.DATABASE_URL);
    need(
      'CLERK_SECRET_KEY',
      !!env.CLERK_SECRET_KEY || !!env.CLERK_JWT_KEY,
      'is required in production (or CLERK_JWT_KEY)',
    );
    need('CROWD_HASH_SECRET', !!env.CROWD_HASH_SECRET);
    need('S3_BUCKET', !!env.S3_BUCKET);
    need('S3_ENDPOINT', !!env.S3_ENDPOINT);
    need('AWS_ACCESS_KEY_ID', !!env.AWS_ACCESS_KEY_ID);
    need('AWS_SECRET_ACCESS_KEY', !!env.AWS_SECRET_ACCESS_KEY);
    need('AWS_REGION', !!env.AWS_REGION);
  })
  .transform((env) => {
    const production = env.NODE_ENV === 'production';
    return {
      ...env,
      LOG_LEVEL: env.LOG_LEVEL ?? (production ? 'info' : 'debug'),
      DATABASE_URL: env.DATABASE_URL ?? DEFAULT_DATABASE_URL,
      CROWD_HASH_SECRET: env.CROWD_HASH_SECRET ?? DEV_CROWD_HASH_SECRET,
      S3_BUCKET: env.S3_BUCKET ?? DEFAULT_S3_BUCKET,
      AWS_REGION: env.AWS_REGION ?? DEV_AWS_REGION,
      APP_ENV: env.APP_ENV ?? (production ? 'prod' : 'dev'),
    };
  });

export type Env = z.infer<typeof envSchema>;

/** Parses and validates the environment. Throws one Error listing every problem. */
export function validateEnv(raw: Record<string, unknown>): Env {
  const result = envSchema.safeParse(raw);
  if (!result.success) {
    const lines = result.error.issues.map((i) => `${i.path.join('.') || 'env'}: ${i.message}`);
    throw new Error(`Invalid configuration:\n  ${lines.join('\n  ')}`);
  }
  return result.data;
}

/** For the migration entry points, which need only the database. */
export function databaseUrlFromEnv(raw: Record<string, string | undefined> = process.env): string {
  const url = raw.DATABASE_URL?.trim();
  if (url) return url;
  if (raw.NODE_ENV === 'production') throw new Error('DATABASE_URL is required in production');
  return DEFAULT_DATABASE_URL;
}
