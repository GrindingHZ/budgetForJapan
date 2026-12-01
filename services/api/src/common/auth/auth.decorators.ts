import { createParamDecorator, ExecutionContext, SetMetadata } from '@nestjs/common';
import type { Request } from 'express';
import type { User } from '../../modules/users/entities/user.entity';

export const IS_PUBLIC_KEY = 'bolui:isPublic';
export const REQUIREMENTS_KEY = 'bolui:requirements';

export type ProfileRequirement = 'consent' | 'username';

/** No token needed (/health, Clerk webhook, dev sign-in list). TR-SEC-01. */
export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);

/** 403 CONSENT_REQUIRED until the user agreed to the upload notice (BR-PRV-01, TC-AUTH-05). */
export const RequiresConsent = () => SetMetadata(REQUIREMENTS_KEY, ['consent']);

/** 403 USERNAME_REQUIRED (and CONSENT_REQUIRED) for social features (BR-ACC-03). */
export const RequiresProfile = () => SetMetadata(REQUIREMENTS_KEY, ['consent', 'username']);

export interface AuthedRequest extends Request {
  user?: User;
}

/** The signed-in user resolved by the global auth guard. */
export const CurrentUser = createParamDecorator((_data: unknown, ctx: ExecutionContext): User => {
  const req = ctx.switchToHttp().getRequest<AuthedRequest>();
  if (!req.user) throw new Error('CurrentUser used on a route without auth');
  return req.user;
});
