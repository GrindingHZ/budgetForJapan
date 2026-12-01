import { NotificationSettingsService } from '../notification-settings.service';
import { UsersRepository } from '../users.repository';

describe('NotificationSettingsService (BR-PSH-01)', () => {
  const repo = {
    listNotificationSettings: jest.fn(),
    upsertNotificationSettings: jest.fn(),
  } as unknown as jest.Mocked<UsersRepository>;
  const svc = new NotificationSettingsService(repo);

  it('defaults to all on, applies stored rows', async () => {
    repo.listNotificationSettings.mockResolvedValueOnce([
      { event: 'new_post', enabled: false },
    ] as never);
    const s = await svc.get('u1');
    expect(s.newPost).toBe(false);
    expect(s.insightReady).toBe(true);
  });

  it('update writes only given fields', async () => {
    repo.listNotificationSettings.mockResolvedValue([]);
    await svc.update('u1', { reaction: false, joinApproved: true });
    expect(repo.upsertNotificationSettings).toHaveBeenCalledWith([
      { userId: 'u1', event: 'join_approved', enabled: true },
      { userId: 'u1', event: 'reaction', enabled: false },
    ]);
  });

  it('isEnabled', async () => {
    repo.listNotificationSettings.mockResolvedValueOnce([
      { event: 'reaction', enabled: false },
    ] as never);
    await expect(svc.isEnabled('u1', 'reaction')).resolves.toBe(false);
    repo.listNotificationSettings.mockResolvedValueOnce([]);
    await expect(svc.isEnabled('u1', 'reaction')).resolves.toBe(true);
  });
});
