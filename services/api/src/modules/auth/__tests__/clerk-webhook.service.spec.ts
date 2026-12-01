import { Webhook } from 'svix';
import { AppConfig } from '../../../config/app-config';
import { UsersService } from '../../users/users.service';
import { ClerkWebhookService } from '../clerk-webhook.service';
import {
  ClerkTokenVerifier,
  FakeClerkGateway,
  RejectingTokenVerifier,
} from '../clerk/clerk.gateway';

const SECRET = `whsec_${Buffer.from('unit-test-secret-unit-test-secret').toString('base64')}`;

describe('ClerkWebhookService (TC-AUTH-02)', () => {
  const users = {
    upsertFromClerk: jest.fn(),
    markDeletingByClerkId: jest.fn(),
  } as unknown as jest.Mocked<UsersService>;
  const svc = new ClerkWebhookService({ clerk: { webhookSecret: SECRET } } as AppConfig, users);

  function signed(payload: object) {
    const body = JSON.stringify(payload);
    const id = 'msg_1';
    const ts = new Date();
    return {
      raw: Buffer.from(body),
      headers: {
        'svix-id': id,
        'svix-timestamp': String(Math.floor(ts.getTime() / 1000)),
        'svix-signature': new Webhook(SECRET).sign(id, ts, body),
      },
    };
  }

  it('verifies a good signature and rejects a bad one', () => {
    const s = signed({ type: 'user.created', data: { id: 'user_1' } });
    expect(svc.verify(s.raw, s.headers).type).toBe('user.created');
    expect(() => svc.verify(s.raw, { ...s.headers, 'svix-signature': 'v1,AAAA' })).toThrow(
      expect.objectContaining({ code: 'VALIDATION_FAILED' }),
    );
    expect(() => svc.verify(undefined, s.headers)).toThrow();
    const unconfigured = new ClerkWebhookService({ clerk: {} } as AppConfig, users);
    expect(() => unconfigured.verify(s.raw, s.headers)).toThrow();
  });

  it('handles created, updated, deleted and other events', async () => {
    await expect(
      svc.handle({
        type: 'user.created',
        data: {
          id: 'u',
          first_name: 'A',
          primary_email_address_id: 'e2',
          email_addresses: [
            { id: 'e1', email_address: 'x@y' },
            { id: 'e2', email_address: 'a@b' },
          ],
        },
      }),
    ).resolves.toBe('upserted');
    expect(users.upsertFromClerk).toHaveBeenCalledWith({
      clerkUserId: 'u',
      email: 'a@b',
      firstName: 'A',
    });
    await svc.handle({ type: 'user.updated', data: { id: 'u' } });
    expect(users.upsertFromClerk).toHaveBeenLastCalledWith({
      clerkUserId: 'u',
      email: null,
      firstName: null,
    });
    users.markDeletingByClerkId.mockResolvedValueOnce(true);
    await expect(svc.handle({ type: 'user.deleted', data: { id: 'u' } })).resolves.toBe(
      'deletion_started',
    );
    users.markDeletingByClerkId.mockResolvedValueOnce(false);
    await expect(svc.handle({ type: 'user.deleted', data: { id: 'u' } })).resolves.toBe('ignored');
    await expect(svc.handle({ type: 'session.created', data: { id: 'u' } })).resolves.toBe(
      'ignored',
    );
    await expect(svc.handle({ type: 'user.created', data: {} })).resolves.toBe('ignored');
  });
});

describe('Clerk gateways', () => {
  it('fake gateway records deletions; rejecting verifier rejects', async () => {
    const g = new FakeClerkGateway();
    g.profiles.set('u', { id: 'u', email: null, firstName: 'A' });
    await expect(g.getUser('u')).resolves.toMatchObject({ firstName: 'A' });
    await expect(g.getUser('x')).resolves.toBeNull();
    await g.deleteUser('u');
    expect(g.deleted).toEqual(['u']);
    await expect(new RejectingTokenVerifier().verify()).rejects.toThrow();
    await expect(
      new ClerkTokenVerifier({ jwtKey: 'not a key', authorizedParties: [] }).verify('a.b.c'),
    ).rejects.toThrow();
  });
});
