import { ExecutionContext } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AppConfig } from '../../config/app-config';
import { TokenVerifier } from '../../modules/auth/clerk/clerk.gateway';
import { User } from '../../modules/users/entities/user.entity';
import { UsersService } from '../../modules/users/users.service';
import { AppVersionGuard, checkAppHeaders } from '../guards/app-version.guard';
import { ClerkAuthGuard, DevAuthGuard, GlobalAuthGuard } from '../guards/auth.guards';
import { ProfileRequirementsGuard } from '../guards/profile-requirements.guard';

function ctx(req: Record<string, unknown>): ExecutionContext {
  return {
    switchToHttp: () => ({ getRequest: () => req }),
    getHandler: () => () => undefined,
    getClass: () => class {},
  } as unknown as ExecutionContext;
}

const user = (over: Partial<User> = {}) =>
  Object.assign(new User(), {
    id: 'u1',
    status: 'active',
    consentVersion: '1',
    username: 'meiling',
    ...over,
  });

describe('checkAppHeaders (TR-NET-08)', () => {
  const cfg = { minAppVersion: 5, appEnv: 'prod' };
  it('426 below MIN_APP_VERSION, 400 for another environment, pass otherwise', () => {
    expect(checkAppHeaders({ version: '4' }, cfg)?.code).toBe('UPGRADE_REQUIRED');
    expect(checkAppHeaders({ version: '5', env: 'staging' }, cfg)?.code).toBe('WRONG_ENVIRONMENT');
    expect(checkAppHeaders({ version: 'v5' }, cfg)?.code).toBe('VALIDATION_FAILED');
    expect(checkAppHeaders({ version: '5', env: 'prod' }, cfg)).toBeNull();
    expect(checkAppHeaders({}, cfg)).toBeNull();
    expect(checkAppHeaders({ env: 'local-usb' }, { minAppVersion: 1, appEnv: 'local' })).toBeNull();
    expect(checkAppHeaders({ env: 'dev' }, { minAppVersion: 1, appEnv: 'dev' })).toBeNull();
    expect(checkAppHeaders({ env: 'local-usb' }, { minAppVersion: 1, appEnv: 'dev' })).toBeNull();
    expect(checkAppHeaders({ env: 'staging' }, { minAppVersion: 1, appEnv: 'dev' })?.code).toBe(
      'WRONG_ENVIRONMENT',
    );
    expect(checkAppHeaders({ env: 'local' }, cfg)?.code).toBe('WRONG_ENVIRONMENT');
  });

  it('the guard reads the headers', () => {
    const g = new AppVersionGuard({ minAppVersion: 5, appEnv: 'prod' } as AppConfig);
    expect(g.canActivate(ctx({ headers: { 'x-app-version': ['9'], 'x-app-env': ' ' } }))).toBe(
      true,
    );
    expect(() => g.canActivate(ctx({ headers: { 'x-app-version': '1' } }))).toThrow(
      'Update the app',
    );
  });
});

describe('auth guards', () => {
  const users = {
    resolveClerkUser: jest.fn(),
    resolveDevUser: jest.fn(),
  } as unknown as jest.Mocked<UsersService>;
  const verifier = { verify: jest.fn() } as unknown as jest.Mocked<TokenVerifier>;

  it('ClerkAuthGuard: no header, bad token, valid token, deleting user', async () => {
    const g = new ClerkAuthGuard(verifier, users);
    await expect(g.canActivate(ctx({ headers: {} }))).rejects.toMatchObject({
      code: 'UNAUTHENTICATED',
    });
    verifier.verify.mockRejectedValueOnce(new Error('bad'));
    await expect(
      g.canActivate(ctx({ headers: { authorization: 'Bearer x' } })),
    ).rejects.toMatchObject({ code: 'UNAUTHENTICATED' });
    verifier.verify.mockResolvedValue({ sub: 'user_1' });
    users.resolveClerkUser.mockResolvedValueOnce(user());
    const req: Record<string, unknown> = { headers: { authorization: 'Bearer tok' } };
    await expect(g.canActivate(ctx(req))).resolves.toBe(true);
    expect((req.user as User).id).toBe('u1');
    users.resolveClerkUser.mockResolvedValueOnce(user({ status: 'deleting' }));
    await expect(
      g.canActivate(ctx({ headers: { authorization: 'Bearer tok' } })),
    ).rejects.toMatchObject({ code: 'UNAUTHENTICATED' });
  });

  it('DevAuthGuard: X-Dev-User required', async () => {
    const g = new DevAuthGuard(users);
    await expect(g.canActivate(ctx({ headers: {} }))).rejects.toMatchObject({
      code: 'UNAUTHENTICATED',
    });
    users.resolveDevUser.mockResolvedValueOnce(user());
    await expect(g.canActivate(ctx({ headers: { 'x-dev-user': ['meiling'] } }))).resolves.toBe(
      true,
    );
  });

  it('GlobalAuthGuard: public routes pass; mode picks the guard', async () => {
    const reflector = { getAllAndOverride: jest.fn() } as unknown as jest.Mocked<Reflector>;
    const clerk = { canActivate: jest.fn().mockResolvedValue(true) } as unknown as ClerkAuthGuard;
    const dev = { canActivate: jest.fn().mockResolvedValue(true) } as unknown as DevAuthGuard;
    reflector.getAllAndOverride.mockReturnValueOnce(true);
    const g = new GlobalAuthGuard(reflector, { isDevAuth: false } as AppConfig, clerk, dev);
    expect(g.canActivate(ctx({}))).toBe(true);
    reflector.getAllAndOverride.mockReturnValue(false);
    await g.canActivate(ctx({}));
    expect(clerk.canActivate).toHaveBeenCalled();
    await new GlobalAuthGuard(reflector, { isDevAuth: true } as AppConfig, clerk, dev).canActivate(
      ctx({}),
    );
    expect(dev.canActivate).toHaveBeenCalled();
  });
});

describe('ProfileRequirementsGuard (BR-PRV-01, BR-ACC-03)', () => {
  const reflector = { getAllAndOverride: jest.fn() } as unknown as jest.Mocked<Reflector>;
  const g = new ProfileRequirementsGuard(reflector);

  it('CONSENT_REQUIRED and USERNAME_REQUIRED', () => {
    reflector.getAllAndOverride.mockReturnValue(['consent', 'username']);
    expect(() => g.canActivate(ctx({ user: user({ consentVersion: null }) }))).toThrow(
      expect.objectContaining({ code: 'CONSENT_REQUIRED' }),
    );
    expect(() => g.canActivate(ctx({ user: user({ username: null }) }))).toThrow(
      expect.objectContaining({ code: 'USERNAME_REQUIRED' }),
    );
    expect(g.canActivate(ctx({ user: user() }))).toBe(true);
    expect(g.canActivate(ctx({}))).toBe(true);
    reflector.getAllAndOverride.mockReturnValue(undefined);
    expect(g.canActivate(ctx({ user: user({ consentVersion: null }) }))).toBe(true);
  });
});
