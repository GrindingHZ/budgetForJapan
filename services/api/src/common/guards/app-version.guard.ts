import { CanActivate, ExecutionContext, Injectable } from '@nestjs/common';
import type { Request } from 'express';
import { AppConfig } from '../../config/app-config';
import { AppError } from '../errors/app-error';

export const APP_VERSION_HEADER = 'x-app-version';
export const APP_ENV_HEADER = 'x-app-env';

/** Pure check behind the guard: returns the error to raise, or null. */
export function checkAppHeaders(
  headers: { version?: string; env?: string },
  config: { minAppVersion: number; appEnv: string },
): AppError | null {
  if (headers.env !== undefined && !envMatches(headers.env, config.appEnv)) {
    return new AppError('WRONG_ENVIRONMENT', 'This app build is for another environment.', {
      appEnv: headers.env,
    });
  }
  if (headers.version !== undefined) {
    if (!/^\d{1,10}$/.test(headers.version)) {
      return AppError.validation('X-App-Version must be the integer versionCode.');
    }
    if (Number(headers.version) < config.minAppVersion) {
      return new AppError('UPGRADE_REQUIRED', 'Update the app to keep syncing.', {
        minAppVersion: config.minAppVersion,
      });
    }
  }
  return null;
}

/** Local builds (emulator "dev", USB "local-usb") all talk to the same local server. */
const LOCAL_FAMILY = /^(dev|local)(-[a-z0-9]+)?$/;

function envMatches(appEnv: string, serverEnv: string): boolean {
  if (appEnv === serverEnv) return true;
  return LOCAL_FAMILY.test(serverEnv) && LOCAL_FAMILY.test(appEnv);
}

/**
 * TR-NET-08: X-App-Version below MIN_APP_VERSION → 426 UPGRADE_REQUIRED; X-App-Env different
 * from APP_ENV → 400 WRONG_ENVIRONMENT. Requests without the headers (scripts, health checks,
 * webhooks) are not app requests and pass. Runs before auth so an old app sees 426, not 401.
 */
@Injectable()
export class AppVersionGuard implements CanActivate {
  constructor(private readonly config: AppConfig) {}

  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest<Request>();
    const error = checkAppHeaders(
      { version: header(req, APP_VERSION_HEADER), env: header(req, APP_ENV_HEADER) },
      this.config,
    );
    if (error) throw error;
    return true;
  }
}

function header(req: Request, name: string): string | undefined {
  const v = req.headers[name];
  const s = Array.isArray(v) ? v[0] : v;
  return s === undefined || s.trim() === '' ? undefined : s.trim();
}
