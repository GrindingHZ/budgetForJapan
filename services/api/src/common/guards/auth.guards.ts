import { CanActivate, ExecutionContext, Injectable, Logger } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AppConfig } from '../../config/app-config';
import { TokenVerifier } from '../../modules/auth/clerk/clerk.gateway';
import type { User } from '../../modules/users/entities/user.entity';
import { UsersService } from '../../modules/users/users.service';
import { AuthedRequest, IS_PUBLIC_KEY } from '../auth/auth.decorators';
import { AppError } from '../errors/app-error';

export const DEV_USER_HEADER = 'x-dev-user';

function assertActive(user: User): User {
  // A user being deleted cannot use the API any more (BR-ACC-08).
  if (user.status !== 'active') throw AppError.unauthenticated('This account is being deleted.');
  return user;
}

/** Authorization: Bearer <Clerk session token> (TR-AUT-01, TR-SEC-01). */
@Injectable()
export class ClerkAuthGuard implements CanActivate {
  private readonly logger = new Logger(ClerkAuthGuard.name);

  constructor(
    private readonly verifier: TokenVerifier,
    private readonly users: UsersService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<AuthedRequest>();
    const auth = req.headers.authorization;
    const match = typeof auth === 'string' ? /^Bearer\s+(\S+)$/i.exec(auth) : null;
    if (!match) throw AppError.unauthenticated();
    let sub: string;
    try {
      sub = (await this.verifier.verify(match[1])).sub;
    } catch (err) {
      this.logger.debug(`Token rejected: ${err instanceof Error ? err.message : 'unknown'}`);
      throw AppError.unauthenticated();
    }
    req.user = assertActive(await this.users.resolveClerkUser(sub));
    return true;
  }
}

/** X-Dev-User: <username> (TR-AUT-02). Only reachable when AUTH_MODE=dev outside production. */
@Injectable()
export class DevAuthGuard implements CanActivate {
  constructor(private readonly users: UsersService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<AuthedRequest>();
    const raw = req.headers[DEV_USER_HEADER];
    const username = Array.isArray(raw) ? raw[0] : raw;
    if (!username) throw AppError.unauthenticated('Send X-Dev-User: <username>.');
    req.user = assertActive(await this.users.resolveDevUser(username));
    return true;
  }
}

/** The one global auth guard: @Public() routes pass, others use Clerk or dev auth. */
@Injectable()
export class GlobalAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly config: AppConfig,
    private readonly clerk: ClerkAuthGuard,
    private readonly dev: DevAuthGuard,
  ) {}

  canActivate(context: ExecutionContext): Promise<boolean> | boolean {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;
    return this.config.isDevAuth ? this.dev.canActivate(context) : this.clerk.canActivate(context);
  }
}
