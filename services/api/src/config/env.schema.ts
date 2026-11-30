import { z } from 'zod';

const emptyToUndefined = (v: unknown): unknown =>
  typeof v === 'string' && v.trim() === '' ? undefined : v;

const optionalString = z.preprocess(emptyToUndefined, z.string().optional());

const booleanString = z.preprocess(
  emptyToUndefined,
  z
    .enum(['true', 'false', '1', '0'])
    .optional()
    .transform((v) => v === 'true' || v === '1'),
);

/** Environment schema (spec 13.11). Unknown variables are ignored. */
export const envSchema = z
  .object({
    NODE_ENV: z.preprocess(
      emptyToUndefined,
      z.enum(['development', 'test', 'production']).default('development'),
    ),
    PORT: z.preprocess(emptyToUndefined, z.coerce.number().int().min(1).max(65535).default(3000)),
    LOG_LEVEL: z.preprocess(
      emptyToUndefined,
      z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
    ),
    DATABASE_URL: z.string().min(1, 'DATABASE_URL is required'),
    AUTH_MODE: z.preprocess(emptyToUndefined, z.enum(['clerk', 'dev']).default('clerk')),
    CLERK_SECRET_KEY: optionalString,
    CLERK_JWT_KEY: optionalString,
    CLERK_AUTHORIZED_PARTIES: optionalString,
    CLERK_WEBHOOK_SECRET: optionalString,
    S3_BUCKET: optionalString,
    AWS_REGION: z.preprocess(emptyToUndefined, z.string().default('ap-southeast-5')),
    S3_ENDPOINT: optionalString,
    S3_PUBLIC_ENDPOINT: optionalString,
    S3_FORCE_PATH_STYLE: booleanString,
    APP_ENV: z.preprocess(emptyToUndefined, z.string().min(1).default('dev')),
    MIN_APP_VERSION: z.preprocess(emptyToUndefined, z.coerce.number().int().min(0).default(1)),
    ANTHROPIC_API_KEY: optionalString,
    AI_PROVIDER: z.preprocess(emptyToUndefined, z.enum(['anthropic', 'fake']).default('fake')),
    AI_GUESS_MODEL: z.preprocess(emptyToUndefined, z.string().default('claude-haiku-5-5')),
    AI_INSIGHT_MODEL: z.preprocess(emptyToUndefined, z.string().default('claude-opus-5-5')),
    CROWD_HASH_SECRET: z.string().min(8, 'CROWD_HASH_SECRET must be at least 8 characters'),
    FCM_SERVICE_ACCOUNT_JSON: optionalString,
  })
  .superRefine((env, ctx) => {
    // TC-AUTH-03: dev auth must never run in production.
    if (env.NODE_ENV === 'production' && env.AUTH_MODE === 'dev') {
      ctx.addIssue({
        code: 'custom',
        path: ['AUTH_MODE'],
        message: 'AUTH_MODE=dev is not allowed when NODE_ENV=production',
      });
    }
    if (env.AUTH_MODE === 'clerk' && !env.CLERK_JWT_KEY && !env.CLERK_SECRET_KEY) {
      ctx.addIssue({
        code: 'custom',
        path: ['CLERK_JWT_KEY'],
        message: 'AUTH_MODE=clerk needs CLERK_JWT_KEY or CLERK_SECRET_KEY',
      });
    }
    if (env.AI_PROVIDER === 'anthropic' && !env.ANTHROPIC_API_KEY) {
      ctx.addIssue({
        code: 'custom',
        path: ['ANTHROPIC_API_KEY'],
        message: 'AI_PROVIDER=anthropic needs ANTHROPIC_API_KEY',
      });
    }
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
