import { INestApplication } from '@nestjs/common';
import { Clock } from '../../src/common/time/clock';
import { InMemoryObjectStorage, ObjectStorage } from '../../src/modules/media/object-storage';
import { LogPushSender, PushSender } from '../../src/modules/notifications/push-sender';
import { api, uname } from './app';
import { paymentData, upsert, uuidv7 } from './sync';

export interface SocialUser {
  username: string;
  id: string;
  displayName: string;
  /** FCM token registered for the user's phone (LogPushSender records pushes per token). */
  token: string;
}

/** A consented dev user with a display name and a registered push token. */
export async function socialUser(
  app: INestApplication,
  prefix = 'u',
  displayName?: string,
): Promise<SocialUser> {
  const username = uname(prefix);
  const name = displayName ?? `${prefix.toUpperCase()} ${username.slice(-4)}`;
  const res = await api(app, username)
    .patch('/v1/me')
    .send({ consentVersion: '1', displayName: name })
    .expect(200);
  const token = `tok-${username}`;
  await api(app, username).put(`/v1/devices/dev-${username}`).send({ fcmToken: token }).expect(200);
  return { username, id: (res.body as { id: string }).id, displayName: name, token };
}

export function pushes(app: INestApplication): LogPushSender {
  return app.get<PushSender, LogPushSender>(PushSender);
}

export function memoryStorage(app: INestApplication): InMemoryObjectStorage {
  return app.get<ObjectStorage, InMemoryObjectStorage>(ObjectStorage);
}

/** Moves the server clock: every service reads time from the Clock singleton. */
export function travel(app: INestApplication, to: Date | null): void {
  const clock = app.get(Clock);
  const spy = jest.spyOn(clock, 'now');
  if (to === null) spy.mockRestore();
  else spy.mockReturnValue(to);
}

export async function befriend(app: INestApplication, a: SocialUser, b: SocialUser) {
  const req = await api(app, a.username)
    .post('/v1/friend-requests')
    .send({ username: b.username })
    .expect(201);
  await api(app, b.username).post(`/v1/friend-requests/${req.body.id}/accept`).expect(200);
}

/** Creates a group owned by `owner` and adds members through join request + approve. */
export async function groupWith(
  app: INestApplication,
  owner: SocialUser,
  members: SocialUser[],
  name = 'Housemates',
): Promise<{ id: string; code: string }> {
  const g = await api(app, owner.username).post('/v1/groups').send({ name }).expect(201);
  for (const m of members) {
    const jr = await api(app, m.username)
      .post('/v1/join-requests')
      .send({ code: g.body.code })
      .expect(201);
    await api(app, owner.username).post(`/v1/join-requests/${jr.body.id}/approve`).expect(200);
  }
  return { id: g.body.id, code: g.body.code };
}

/** Saves payments through sync like the phone does; returns their ids. */
export async function syncPayments(
  app: INestApplication,
  user: SocialUser,
  payments: Record<string, unknown>[],
): Promise<string[]> {
  const ids: string[] = [];
  for (let i = 0; i < payments.length; i += 200) {
    const batch = payments.slice(i, i + 200).map((p) => {
      const id = uuidv7();
      ids.push(id);
      return upsert('payment', id, paymentData(p));
    });
    const res = await api(app, user.username)
      .post('/v1/sync/push')
      .send({ deviceId: `dev-${user.username}`, changes: batch })
      .expect(200);
    for (const r of res.body.results) expect(r.status).toBe('applied');
  }
  return ids;
}
