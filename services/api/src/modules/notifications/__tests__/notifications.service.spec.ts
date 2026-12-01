import { DevicesService } from '../../devices/devices.service';
import { NotificationsRepository } from '../notifications.repository';
import { NotificationsService } from '../notifications.service';
import { FcmPushSender, LogPushSender } from '../push-sender';

describe('NotificationsService (BR-PSH-01/02, TC-PSH-01..03)', () => {
  const NOW = new Date('2026-11-30T04:00:00Z');
  let repo: jest.Mocked<NotificationsRepository>;
  let devices: jest.Mocked<DevicesService>;
  let sender: LogPushSender;
  let svc: NotificationsService;

  beforeEach(() => {
    repo = {
      usersWithEventOff: jest.fn().mockResolvedValue([]),
      tryTakeThrottle: jest.fn().mockResolvedValue(true),
    } as unknown as jest.Mocked<NotificationsRepository>;
    devices = {
      tokensForUsers: jest.fn((ids: string[]) =>
        Promise.resolve(ids.map((userId) => ({ userId, token: `tok-${userId}` }))),
      ),
      removeToken: jest.fn().mockResolvedValue(1),
    } as unknown as jest.Mocked<DevicesService>;
    sender = new LogPushSender();
    svc = new NotificationsService(repo, devices, sender, { now: () => NOW });
  });

  it('sends the 7.5 text to every recipient whose toggle is on', async () => {
    repo.usersWithEventOff.mockResolvedValueOnce(['b']);
    const r = await svc.notify('join_approved', ['a', 'b', 'a'], {
      groupName: 'Housemates',
      groupId: 'g1',
    });
    expect(repo.usersWithEventOff).toHaveBeenCalledWith('join_approved', ['a', 'b']);
    expect(r).toEqual({ recipients: ['a'], sent: 1, throttled: false, invalidTokensRemoved: 0 });
    expect(sender.sent).toEqual([
      {
        token: 'tok-a',
        title: 'BoLui',
        body: 'You joined Housemates',
        data: { type: 'join_approved', id: 'g1' },
      },
    ]);
    expect(sender.sentTo('tok-a')).toHaveLength(1);
  });

  it('does nothing without recipients or when all turned the event off', async () => {
    expect((await svc.notify('new_post', [], {} as never)).sent).toBe(0);
    repo.usersWithEventOff.mockResolvedValueOnce(['a']);
    const r = await svc.notify('insight_ready', ['a'], { month: '2026-10' });
    expect(r.sent).toBe(0);
    expect(repo.tryTakeThrottle).not.toHaveBeenCalled();
    expect(sender.sent).toHaveLength(0);
  });

  it('throttles reaction pushes per post (TC-PSH-02)', async () => {
    repo.tryTakeThrottle.mockResolvedValueOnce(true).mockResolvedValueOnce(false);
    const payload = { reactorName: 'Aiman', othersCount: 0, postId: 'p1' };
    expect((await svc.notify('reaction', ['author'], payload)).sent).toBe(1);
    const second = await svc.notify('reaction', ['author'], payload);
    expect(second).toMatchObject({ sent: 0, throttled: true });
    expect(repo.tryTakeThrottle).toHaveBeenCalledWith('reaction:p1', NOW, 10 * 60_000);
    expect(sender.sent).toHaveLength(1);
  });

  it('removes tokens FCM reports as invalid (TC-PSH-03)', async () => {
    sender.invalidTokens.add('tok-a');
    const r = await svc.notify('friend_request_received', ['a', 'b'], {
      fromName: 'Mei',
      requestId: 'r1',
    });
    expect(devices.removeToken).toHaveBeenCalledWith('tok-a');
    expect(r.invalidTokensRemoved).toBe(1);
    expect(sender.sent.map((m) => m.token)).toEqual(['tok-b']);
  });

  it('never throws: a failing sender is logged and ignored', async () => {
    devices.tokensForUsers.mockRejectedValueOnce(new Error('db down'));
    await expect(
      svc.notify('join_approved', ['a'], { groupName: 'g', groupId: 'g' }),
    ).resolves.toMatchObject({ sent: 0 });
    devices.tokensForUsers.mockRejectedValueOnce('boom');
    await expect(svc.sendSync(['a'])).resolves.toBe(0);
  });

  it('sends data-only sync messages and dev test pushes', async () => {
    expect(await svc.sendSync(['a', 'b'])).toBe(2);
    expect(sender.sent[0]).toEqual({ token: 'tok-a', data: { type: 'sync' } });
    expect(await svc.sendTest('a')).toEqual({ devices: 1, pushEnabled: false });
    expect(sender.sent[2]).toMatchObject({ token: 'tok-a', data: { type: 'test' } });
    sender.clear();
    expect(sender.sent).toHaveLength(0);
  });
});

describe('FcmPushSender', () => {
  it('maps FCM responses and flags dead tokens', async () => {
    const sendEach = jest.fn().mockResolvedValue({
      successCount: 1,
      failureCount: 2,
      responses: [
        { success: true },
        { success: false, error: { code: 'messaging/registration-token-not-registered' } },
        { success: false, error: { code: 'messaging/internal-error' } },
      ],
    });
    const fcm = new FcmPushSender({ sendEach });
    const res = await fcm.send([
      { token: 'a', title: 'BoLui', body: 'hi', data: { type: 'x', id: '1' } },
      { token: 'b', data: { type: 'sync' } },
      { token: 'c', data: { type: 'sync' } },
    ]);
    expect(res).toEqual([
      { token: 'a', ok: true, invalidToken: false },
      {
        token: 'b',
        ok: false,
        invalidToken: true,
        errorCode: 'messaging/registration-token-not-registered',
      },
      { token: 'c', ok: false, invalidToken: false, errorCode: 'messaging/internal-error' },
    ]);
    const sent = sendEach.mock.calls[0][0];
    expect(sent[0]).toMatchObject({ notification: { title: 'BoLui', body: 'hi' } });
    expect(sent[1].notification).toBeUndefined();
    expect(fcm.enabled).toBe(true);
  });

  it('refuses a broken service account JSON', () => {
    expect(() => FcmPushSender.fromServiceAccountJson('{not json')).toThrow();
  });
});
