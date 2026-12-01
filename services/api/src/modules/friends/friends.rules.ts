/** Friend rules (BR-FRD-01..04, Appendix A). Pure: no Nest, no TypeORM. */
import type { ErrorCode } from '../../common/errors/error-codes';

export const MAX_FRIENDS = 500;
export const FRIEND_REQUEST_EXPIRY_DAYS = 30;
export const DECLINE_RESEND_DAYS = 7;

const DAY_MS = 24 * 60 * 60 * 1000;

/** Friendships are stored once with user_a_id < user_b_id (uuid order = lower-case hex order). */
export function orderedPair(x: string, y: string): [string, string] {
  const a = x.toLowerCase();
  const b = y.toLowerCase();
  return a < b ? [a, b] : [b, a];
}

/** BR-FRD-02: a request expires 30 days after it was sent. */
export function requestExpiresAt(createdAt: Date): Date {
  return new Date(createdAt.getTime() + FRIEND_REQUEST_EXPIRY_DAYS * DAY_MS);
}

export function isRequestExpired(createdAt: Date, now: Date): boolean {
  return now.getTime() >= requestExpiresAt(createdAt).getTime();
}

/** BR-FRD-02: a declined request can be sent again 7 days after the decline. */
export function resendAllowedAt(declinedAt: Date): Date {
  return new Date(declinedAt.getTime() + DECLINE_RESEND_DAYS * DAY_MS);
}

/** What the server knows when a user sends a friend request. */
export interface SendRequestState {
  isSelf: boolean;
  /** The target blocked the caller: the caller cannot find them (BR-FRD-04). */
  blockedByTarget: boolean;
  /** The caller blocked the target: unblock first. */
  callerBlockedTarget: boolean;
  alreadyFriends: boolean;
  /** Live (not expired) pending request caller → target. */
  outgoingPending: boolean;
  /** Live pending request target → caller: both asked, so they become friends at once. */
  incomingPending: boolean;
  /** decided_at of the caller's latest declined request to the target. */
  lastDeclinedAt: Date | null;
  callerFriendCount: number;
  targetFriendCount: number;
  now: Date;
}

export type SendRequestDecision =
  | { kind: 'refuse'; code: ErrorCode; message: string; details?: Record<string, unknown> }
  | { kind: 'accept_incoming' }
  | { kind: 'create' };

function refuse(
  code: ErrorCode,
  message: string,
  details?: Record<string, unknown>,
): SendRequestDecision {
  return { kind: 'refuse', code, message, ...(details ? { details } : {}) };
}

/** BR-FRD-01..04 decision for POST /v1/friend-requests, in the order the checks apply. */
export function decideSendRequest(s: SendRequestState): SendRequestDecision {
  if (s.isSelf) return refuse('VALIDATION_FAILED', 'You cannot add yourself.');
  if (s.blockedByTarget) return refuse('NOT_FOUND', 'User not found.');
  if (s.callerBlockedTarget) return refuse('BLOCKED', 'Unblock this user first.');
  if (s.alreadyFriends) return refuse('ALREADY_FRIENDS', 'You are already friends.');
  if (s.outgoingPending) return refuse('REQUEST_EXISTS', 'You already sent a request.');
  const full = friendLimitProblem(s.callerFriendCount, s.targetFriendCount);
  if (s.incomingPending) return full ?? { kind: 'accept_incoming' };
  if (s.lastDeclinedAt) {
    const allowedAt = resendAllowedAt(s.lastDeclinedAt);
    if (s.now.getTime() < allowedAt.getTime()) {
      return refuse('REQUEST_EXISTS', 'You can send a new request 7 days after a decline.', {
        retryAfter: allowedAt.toISOString(),
      });
    }
  }
  return full ?? { kind: 'create' };
}

/** BR-FRD-03: at most 500 friends on either side. */
export function friendLimitProblem(
  callerCount: number,
  otherCount: number,
): SendRequestDecision | null {
  if (callerCount >= MAX_FRIENDS) {
    return refuse('FRIEND_LIMIT_REACHED', `You already have ${MAX_FRIENDS} friends.`, {
      who: 'you',
    });
  }
  if (otherCount >= MAX_FRIENDS) {
    return refuse('FRIEND_LIMIT_REACHED', `This user already has ${MAX_FRIENDS} friends.`, {
      who: 'them',
    });
  }
  return null;
}
