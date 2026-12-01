import { Logger } from '@nestjs/common';
import { createClerkClient, verifyToken } from '@clerk/backend';

export interface ClerkProfile {
  id: string;
  email: string | null;
  firstName: string | null;
}

/**
 * Clerk Backend API behind an interface (TR-AUT), so code paths run without Clerk keys:
 * FakeClerkGateway is used when CLERK_SECRET_KEY is unset.
 */
export abstract class ClerkGateway {
  abstract getUser(clerkUserId: string): Promise<ClerkProfile | null>;
  /** Deletes the Clerk user (BR-ACC-08). An already deleted user is not an error. */
  abstract deleteUser(clerkUserId: string): Promise<void>;
}

export class RealClerkGateway extends ClerkGateway {
  private readonly client: ReturnType<typeof createClerkClient>;

  constructor(secretKey: string) {
    super();
    this.client = createClerkClient({ secretKey });
  }

  async getUser(clerkUserId: string): Promise<ClerkProfile | null> {
    try {
      const u = await this.client.users.getUser(clerkUserId);
      const primary =
        u.emailAddresses.find((e) => e.id === u.primaryEmailAddressId) ?? u.emailAddresses[0];
      return { id: u.id, email: primary?.emailAddress ?? null, firstName: u.firstName ?? null };
    } catch (err) {
      if (statusOf(err) === 404) return null;
      throw err;
    }
  }

  async deleteUser(clerkUserId: string): Promise<void> {
    try {
      await this.client.users.deleteUser(clerkUserId);
    } catch (err) {
      if (statusOf(err) === 404) return;
      throw err;
    }
  }
}

/** Log-only stand-in when Clerk is not configured (local, CI). Records calls for tests. */
export class FakeClerkGateway extends ClerkGateway {
  private readonly logger = new Logger('FakeClerkGateway');
  readonly deleted: string[] = [];
  readonly profiles = new Map<string, ClerkProfile>();

  async getUser(clerkUserId: string): Promise<ClerkProfile | null> {
    return this.profiles.get(clerkUserId) ?? null;
  }

  async deleteUser(clerkUserId: string): Promise<void> {
    this.deleted.push(clerkUserId);
    this.logger.log(`Would delete Clerk user ${clerkUserId}`);
  }
}

function statusOf(err: unknown): number | undefined {
  if (err && typeof err === 'object' && 'status' in err) {
    const s = err.status;
    return typeof s === 'number' ? s : undefined;
  }
  return undefined;
}

export interface VerifiedToken {
  sub: string;
}

/** Verifies Clerk session tokens (networkless with CLERK_JWT_KEY). */
export abstract class TokenVerifier {
  abstract verify(token: string): Promise<VerifiedToken>;
}

export class ClerkTokenVerifier extends TokenVerifier {
  constructor(
    private readonly options: {
      jwtKey?: string;
      secretKey?: string;
      authorizedParties: string[];
    },
  ) {
    super();
  }

  async verify(token: string): Promise<VerifiedToken> {
    const payload = await verifyToken(token, {
      jwtKey: this.options.jwtKey,
      secretKey: this.options.secretKey,
      // TR-NET-06: a token from another Clerk instance / party is rejected (TC-AUTH-01).
      authorizedParties:
        this.options.authorizedParties.length > 0 ? this.options.authorizedParties : undefined,
      // TR-NET-10: 10 s clock skew allowance.
      clockSkewInMs: 10_000,
    });
    if (typeof payload.sub !== 'string' || payload.sub.length === 0) {
      throw new Error('Token has no subject');
    }
    if (this.options.authorizedParties.length > 0 && typeof payload.azp !== 'string') {
      throw new Error('Token has no authorized party');
    }
    return { sub: payload.sub };
  }
}

/** Used with dev auth (tests) or without Clerk keys: no token is ever accepted. */
export class RejectingTokenVerifier extends TokenVerifier {
  async verify(): Promise<VerifiedToken> {
    throw new Error('Clerk tokens are not accepted in this mode');
  }
}
