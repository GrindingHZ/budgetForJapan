import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { buildOpenApiDocument, createApp } from '../bootstrap';
import { AppConfig } from '../config/app-config';

/** packages/api-contract/openapi.json, relative to services/api. */
export const CONTRACT_PATH = resolve(__dirname, '../../../../packages/api-contract/openapi.json');

/** Recursively sorts object keys so the output is byte-for-byte deterministic. */
export function sortKeys(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(sortKeys);
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.keys(value as Record<string, unknown>)
        .sort()
        .map((k) => [k, sortKeys((value as Record<string, unknown>)[k])]),
    );
  }
  return value;
}

/**
 * Builds the OpenAPI document from the Nest app without a database (connectDatabase: false).
 * Generated with dev auth so the dev-only routes are documented (tagged "dev").
 */
export async function generateOpenApi(): Promise<string> {
  const config = AppConfig.fromEnv({
    NODE_ENV: 'development',
    DATABASE_URL: 'postgres://openapi:openapi@127.0.0.1:1/openapi',
    AUTH_MODE: 'dev',
    APP_ENV: 'local',
    CROWD_HASH_SECRET: 'openapi-generation-only',
    LOG_LEVEL: 'silent',
  });
  const app = await createApp({ config, connectDatabase: false, silent: true });
  await app.init();
  const pkg = JSON.parse(readFileSync(resolve(__dirname, '../../package.json'), 'utf8')) as {
    version: string;
  };
  const doc = buildOpenApiDocument(app, pkg.version);
  await app.close();
  return `${JSON.stringify(sortKeys(doc), null, 2)}\n`;
}

async function main(): Promise<void> {
  const check = process.argv.includes('--check');
  const generated = await generateOpenApi();
  if (check) {
    let committed = '';
    try {
      committed = readFileSync(CONTRACT_PATH, 'utf8');
    } catch {
      // missing file = drift
    }
    if (committed !== generated) {
      console.error(
        `OpenAPI drift: ${CONTRACT_PATH} differs from the generated contract. Run npm run openapi.`,
      );
      process.exit(1);
    }
    console.log('OpenAPI contract is up to date.');
    return;
  }
  mkdirSync(dirname(CONTRACT_PATH), { recursive: true });
  writeFileSync(CONTRACT_PATH, generated);
  console.log(`Wrote ${CONTRACT_PATH}`);
}

if (require.main === module) {
  main().catch((err: unknown) => {
    console.error(err);
    process.exit(1);
  });
}
