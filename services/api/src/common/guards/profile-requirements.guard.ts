import { CanActivate, ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AuthedRequest, ProfileRequirement, REQUIREMENTS_KEY } from '../auth/auth.decorators';
import { AppError } from '../errors/app-error';

/** CONSENT_REQUIRED / USERNAME_REQUIRED (403) for routes marked @RequiresConsent / @RequiresProfile. */
@Injectable()
export class ProfileRequirementsGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const needs = this.reflector.getAllAndOverride<ProfileRequirement[] | undefined>(
      REQUIREMENTS_KEY,
      [context.getHandler(), context.getClass()],
    );
    if (!needs?.length) return true;
    const user = context.switchToHttp().getRequest<AuthedRequest>().user;
    if (!user) return true;
    if (needs.includes('consent') && user.consentVersion === null) {
      throw new AppError('CONSENT_REQUIRED', 'Agree to the data notice before syncing.');
    }
    if (needs.includes('username') && user.username === null) {
      throw new AppError('USERNAME_REQUIRED', 'Pick a username first.');
    }
    return true;
  }
}
