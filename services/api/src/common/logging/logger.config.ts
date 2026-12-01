import { randomUUID } from 'node:crypto';
import type { IncomingMessage, ServerResponse } from 'node:http';
import type { Params } from 'nestjs-pino';
import type { LoggerOptions } from 'pino';
import type { AuthedRequest } from '../auth/auth.decorators';

/** Field names never written to logs (TR-SEC-03, BR-PRV-03). */
export const REDACTED_FIELDS = [
  'rawNotificationText',
  'raw_notification_text',
  'caption',
  'email',
  'token',
  'fcmToken',
  'fcm_token',
  'authorization',
  'password',
  'secret',
] as const;

/** pino redact paths: each field at the top level and up to four levels deep, plus headers. */
export function redactPaths(): string[] {
  const paths: string[] = [
    'req.headers.authorization',
    'req.headers.cookie',
    'req.headers["x-dev-user"]',
    'req.headers["svix-signature"]',
  ];
  for (const f of REDACTED_FIELDS) {
    paths.push(f, `*.${f}`, `*.*.${f}`, `*.*.*.${f}`, `*.*.*.*.${f}`);
  }
  return paths;
}

export function basePinoOptions(level: string): LoggerOptions {
  return {
    level,
    redact: { paths: redactPaths(), censor: '[REDACTED]' },
    base: { service: 'bolui-api' },
    timestamp: () => `,"time":"${new Date().toISOString()}"`,
  };
}

/**
 * nestjs-pino / pino-http options. JSON lines with request id, user id, route, status and
 * duration. Request and response bodies are never logged (TR-SEC-03).
 */
export function pinoHttpParams(level: string): Params {
  return {
    pinoHttp: {
      ...basePinoOptions(level),
      genReqId: (req: IncomingMessage, res: ServerResponse) => {
        const incoming = req.headers['x-request-id'];
        const id =
          typeof incoming === 'string' && /^[A-Za-z0-9-]{8,64}$/.test(incoming)
            ? incoming
            : randomUUID();
        res.setHeader('x-request-id', id);
        return id;
      },
      customProps: (req: IncomingMessage) => {
        const r = req as unknown as AuthedRequest;
        return { userId: r.user?.id, route: (r as { route?: { path?: string } }).route?.path };
      },
      serializers: {
        req: (req: { id?: unknown; method?: string; url?: string }) => ({
          id: req.id,
          method: req.method,
          url: req.url?.split('?')[0],
        }),
        res: (res: { statusCode?: number }) => ({ statusCode: res.statusCode }),
      },
      customLogLevel: (_req: IncomingMessage, res: ServerResponse, err?: Error) =>
        err || res.statusCode >= 500 ? 'error' : res.statusCode >= 400 ? 'warn' : 'info',
      autoLogging: { ignore: (req: IncomingMessage) => req.url === '/health' },
      quietReqLogger: true,
    },
  };
}
