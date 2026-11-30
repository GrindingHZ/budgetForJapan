import { existsSync } from 'node:fs';
import { SwaggerModule } from '@nestjs/swagger';
import { buildOpenApiDocument, createApp } from './bootstrap';
import { AppConfig } from './config/app-config';

async function main(): Promise<void> {
  if (existsSync('.env')) process.loadEnvFile('.env');
  // Throws on invalid configuration, e.g. AUTH_MODE=dev with NODE_ENV=production (TC-AUTH-03).
  const config = AppConfig.fromEnv(process.env);
  const app = await createApp({ config });
  if (!config.isProduction) {
    SwaggerModule.setup(
      'docs',
      app,
      buildOpenApiDocument(app, process.env.npm_package_version ?? '0.1.0'),
    );
  }
  await app.listen(config.port, '0.0.0.0');
}

main().catch((err: unknown) => {
  console.error(err instanceof Error ? err.message : err);
  process.exit(1);
});
