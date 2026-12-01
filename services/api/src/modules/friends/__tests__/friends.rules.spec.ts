import {
  decideSendRequest,
  friendLimitProblem,
  isRequestExpired,
  MAX_FRIENDS,
  orderedPair,
  requestExpiresAt,
  resendAllowedAt,
  SendRequestState,
} from '../friends.rules';

const NOW = new Date('2026-11-30T00:00:00Z');
const DAY = 86_400_000;

function state(over: Partial<SendRequestState> = {}): SendRequestState {
  return {
    isSelf: false,
    blockedByTarget: false,
    callerBlockedTarget: false,
    alreadyFriends: false,
    outgoingPending: false,
    incomingPending: false,
    lastDeclinedAt: null,
    callerFriendCount: 0,
    targetFriendCount: 0,
    now: NOW,
    ...over,
  };
}

describe('friends.rules (BR-FRD-01..04)', () => {
  it('orders a friendship pair once (a < b)', () => {
    expect(orderedPair('b', 'a')).toEqual(['a', 'b']);
    expect(orderedPair('A1', 'b2')).toEqual(['a1', 'b2']);
  });

  it('BR-FRD-02: requests expire after 30 days; a decline can be resent after 7', () => {
    expect(requestExpiresAt(NOW).getTime() - NOW.getTime()).toBe(30 * DAY);
    expect(isRequestExpired(NOW, new Date(NOW.getTime() + 30 * DAY - 1))).toBe(false);
    expect(isRequestExpired(NOW, new Date(NOW.getTime() + 30 * DAY))).toBe(true);
    expect(resendAllowedAt(NOW).getTime() - NOW.getTime()).toBe(7 * DAY);
  });

  it('refuses in rule order', () => {
    const code = (s: Partial<SendRequestState>) => {
      const d = decideSendRequest(state(s));
      return d.kind === 'refuse' ? d.code : d.kind;
    };
    expect(code({ isSelf: true })).toBe('VALIDATION_FAILED');
    expect(code({ blockedByTarget: true, callerBlockedTarget: true })).toBe('NOT_FOUND');
    expect(code({ callerBlockedTarget: true })).toBe('BLOCKED');
    expect(code({ alreadyFriends: true })).toBe('ALREADY_FRIENDS');
    expect(code({ outgoingPending: true, incomingPending: true })).toBe('REQUEST_EXISTS');
    expect(code({})).toBe('create');
  });

  it('BR-FRD-02: mutual requests → friends at once (limits still apply)', () => {
    expect(decideSendRequest(state({ incomingPending: true }))).toEqual({
      kind: 'accept_incoming',
    });
    const full = decideSendRequest(
      state({ incomingPending: true, targetFriendCount: MAX_FRIENDS }),
    );
    expect(full).toMatchObject({ kind: 'refuse', code: 'FRIEND_LIMIT_REACHED' });
  });

  it('TC-FRD-04: resend on day 6 refused, day 8 allowed', () => {
    const declinedAt = new Date(NOW.getTime() - 6 * DAY);
    const d6 = decideSendRequest(state({ lastDeclinedAt: declinedAt }));
    expect(d6).toMatchObject({ kind: 'refuse', code: 'REQUEST_EXISTS' });
    expect(d6.kind === 'refuse' && d6.details?.retryAfter).toBe(
      new Date(declinedAt.getTime() + 7 * DAY).toISOString(),
    );
    const d8 = decideSendRequest(state({ lastDeclinedAt: new Date(NOW.getTime() - 8 * DAY) }));
    expect(d8).toEqual({ kind: 'create' });
  });

  it('TC-FRD-06 / BR-FRD-03: at most 500 friends on either side', () => {
    expect(friendLimitProblem(MAX_FRIENDS - 1, MAX_FRIENDS - 1)).toBeNull();
    expect(friendLimitProblem(MAX_FRIENDS, 0)).toMatchObject({ details: { who: 'you' } });
    expect(friendLimitProblem(0, MAX_FRIENDS)).toMatchObject({ details: { who: 'them' } });
    expect(decideSendRequest(state({ callerFriendCount: MAX_FRIENDS }))).toMatchObject({
      code: 'FRIEND_LIMIT_REACHED',
    });
  });
});
