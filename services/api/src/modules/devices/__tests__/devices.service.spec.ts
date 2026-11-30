import { DevicesRepository } from '../devices.repository';
import { DevicesService } from '../devices.service';
import { Device } from '../entities/device.entity';

describe('DevicesService (TR-PSH-10)', () => {
  const NOW = new Date('2026-11-30T00:00:00Z');
  const repo = {
    transaction: jest.fn((fn: (m: unknown) => unknown) => fn({})),
    findById: jest.fn(),
    releaseToken: jest.fn(),
    save: jest.fn((row: Device) => Promise.resolve(row)),
    deleteOwned: jest.fn(),
    listTokens: jest.fn(),
    listTokensForUsers: jest.fn(),
    clearToken: jest.fn(),
  } as unknown as jest.Mocked<DevicesRepository>;
  const svc = new DevicesService(repo, { now: () => NOW });
  beforeEach(() => jest.clearAllMocks());

  it('registers a new device and releases the token from other rows', async () => {
    repo.findById.mockResolvedValueOnce(null);
    const dto = await svc.put('u1', 'dev-1', { fcmToken: 'tok', appVersion: '3' });
    expect(repo.releaseToken).toHaveBeenCalledWith('tok', 'dev-1', {});
    expect(dto).toEqual({
      deviceId: 'dev-1',
      pushEnabled: true,
      appVersion: '3',
      lastSeenAt: NOW.toISOString(),
    });
  });

  it('keeps the token when omitted; drops it when the phone changed user', async () => {
    repo.findById.mockResolvedValueOnce(
      Object.assign(new Device(), { id: 'dev-1', userId: 'u1', fcmToken: 'tok', appVersion: '3' }),
    );
    expect((await svc.put('u1', 'dev-1', {})).pushEnabled).toBe(true);
    repo.findById.mockResolvedValueOnce(
      Object.assign(new Device(), { id: 'dev-1', userId: 'u1', fcmToken: 'tok', appVersion: '3' }),
    );
    expect((await svc.put('u2', 'dev-1', {})).pushEnabled).toBe(false);
    repo.findById.mockResolvedValueOnce(null);
    expect((await svc.put('u2', 'dev-2', { fcmToken: null })).pushEnabled).toBe(false);
    expect(repo.releaseToken).toHaveBeenCalledTimes(1); // only for the kept token
  });

  it('remove and tokensFor', async () => {
    await svc.remove('u1', 'dev-1');
    expect(repo.deleteOwned).toHaveBeenCalledWith('u1', 'dev-1');
    repo.listTokens.mockResolvedValueOnce([
      Object.assign(new Device(), { fcmToken: 'a' }),
      Object.assign(new Device(), { fcmToken: null }),
    ]);
    await expect(svc.tokensFor('u1')).resolves.toEqual(['a']);
  });

  it('tokensForUsers (push fan-out) and removeToken (TC-PSH-03)', async () => {
    repo.listTokensForUsers.mockResolvedValueOnce([
      Object.assign(new Device(), { userId: 'u1', fcmToken: 'a' }),
      Object.assign(new Device(), { userId: 'u2', fcmToken: null }),
    ]);
    await expect(svc.tokensForUsers(['u1', 'u2', 'u1'])).resolves.toEqual([
      { userId: 'u1', token: 'a' },
    ]);
    expect(repo.listTokensForUsers).toHaveBeenCalledWith(['u1', 'u2']);
    repo.clearToken.mockResolvedValueOnce(1);
    await expect(svc.removeToken('a')).resolves.toBe(1);
  });
});
