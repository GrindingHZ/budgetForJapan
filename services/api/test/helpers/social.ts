import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { Clock } from '../../src/common/time/clock';
import { InMemoryObjectStorage, ObjectStorage } from '../../src/modules/media/object-storage';
import { api, uname } from './app';
import { paymentData, upsert, uuidv7 } from './sync';

export interface SocialUser {
  username: string;
  id: string;
  displayName: string;
}

/** A consented dev user with a display name. */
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
  return { username, id: (res.body as { id: string }).id, displayName: name };
}

export interface InboxItem {
  type: string;
  body: string;
  target: { type: string; id: string } | null;
}

/** The user's stored notifications, oldest first, straight from the table. */
export async function inbox(app: INestApplication, user: { id: string }): Promise<InboxItem[]> {
  const rows: { type: string; body: string; target_type: string | null; target_id: string }[] =
    await app.get(DataSource).query(
      `SELECT type, body, target_type, target_id FROM user_notifications
          WHERE user_id = $1 ORDER BY created_at, id`,
      [user.id],
    );
  return rows.map((r) => ({
    type: r.type,
    body: r.body,
    target: r.target_type ? { type: r.target_type, id: r.target_id } : null,
  }));
}

/** Every stored notification, for raw-text leak scans. */
export async function allInboxText(app: INestApplication): Promise<string> {
  const rows: unknown[] = await app.get(DataSource).query(`SELECT * FROM user_notifications`);
  return JSON.stringify(rows);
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
