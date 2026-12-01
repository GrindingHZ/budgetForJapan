import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

export interface Config {
  port: number;
  host: string;
  scenariosDir: string;
  leaseMs: number;
  maxWaitS: number;
  logLevel: string;
}

/** Package root (works from src/ under tsx and from dist/ after build). */
export const PACKAGE_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');

function intEnv(env: NodeJS.ProcessEnv, key: string, fallback: number): number {
  const raw = env[key];
  if (raw === undefined || raw === '') return fallback;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < 0) throw new Error(`${key} must be a non-negative integer, got "${raw}"`);
  return n;
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  return {
    port: intEnv(env, 'PORT', 7070),
    host: env['HOST'] || '0.0.0.0',
    scenariosDir: resolve(PACKAGE_ROOT, env['SCENARIOS_DIR'] || 'scenarios'),
    leaseMs: intEnv(env, 'LEASE_MS', 30_000),
    maxWaitS: intEnv(env, 'MAX_WAIT_S', 60),
    logLevel: env['LOG_LEVEL'] || 'info',
  };
}
