import { INestApplication } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, OpenAPIObject, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { Logger } from 'nestjs-pino';
import { AppModule, AppModuleOptions } from './app.module';
import { createValidationPipe } from './common/errors/validation';
import { jsonBodyParser } from './common/http/body-parsers';

export const API_PREFIX = 'v1';

export interface CreateAppOptions extends AppModuleOptions {
  /** Keep Nest's own console logger quiet (tests, OpenAPI generation). */
  silent?: boolean;
}

/** Builds the HTTP app exactly as production runs it; used by main, e2e tests and OpenAPI. */
export async function createApp(options: CreateAppOptions): Promise<NestExpressApplication> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule.register(options), {
    bodyParser: false,
    bufferLogs: true,
    // CORS stays off: the Android app is not a browser (spec 12.8, TR-SEC-02).
    cors: false,
    logger: options.silent ? false : undefined,
  });
  if (!options.silent) app.useLogger(app.get(Logger));
  app.set('trust proxy', 1);
  app.disable('x-powered-by');
  app.use(helmet());
  app.use(jsonBodyParser());
  app.setGlobalPrefix(API_PREFIX, { exclude: ['health'] });
  app.useGlobalPipes(createValidationPipe());
  app.enableShutdownHooks();
  return app;
}

export function buildOpenApiDocument(app: INestApplication, version: string): OpenAPIObject {
  const config = new DocumentBuilder()
    .setTitle('BoLui API')
    .setDescription(
      'REST API for the BoLui Android app (spec 13). JSON in camelCase, money as 2-decimal strings, ' +
        'timestamps ISO-8601 UTC. Errors: {error:{code,message,details}}.',
    )
    .setVersion(version)
    .addServer('http://localhost:3000', 'Local stack')
    .addBearerAuth(
      { type: 'http', scheme: 'bearer', bearerFormat: 'JWT', description: 'Clerk session token' },
      'clerk',
    )
    .addApiKey(
      { type: 'apiKey', in: 'header', name: 'X-Dev-User', description: 'AUTH_MODE=dev only' },
      'devUser',
    )
    .build();
  return SwaggerModule.createDocument(app, config, {
    operationIdFactory: (_controllerKey: string, methodKey: string) => methodKey,
  });
}
