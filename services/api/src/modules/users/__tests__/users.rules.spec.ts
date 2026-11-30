import {
  canChangeUsername,
  defaultDisplayName,
  friendLink,
  FRIEND_CODE_ALPHABET,
  generateFriendCode,
  isPreviousUsernameReserved,
  isValidUsername,
  normalizeDisplayName,
  normalizeUsername,
  usernameChangeAllowedAt,
} from '../users.rules';

describe('users.rules (BR-ACC-03/04/05)', () => {
  it('TC-AUTH-04 username formats', () => {
    expect(isValidUsername(normalizeUsername('ab'))).toBe(false);
    expect(isValidUsername(normalizeUsername('1abc'))).toBe(false);
    expect(isValidUsername(normalizeUsername('a_b.c'))).toBe(true);
    expect(normalizeUsername('  ABC ')).toBe('abc');
    expect(isValidUsername('abc')).toBe(true);
    expect(isValidUsername('a'.repeat(20))).toBe(true);
    expect(isValidUsername('a'.repeat(21))).toBe(false);
    expect(isValidUsername('ab-c')).toBe(false);
    expect(isValidUsername('_abc')).toBe(false);
  });

  it('BR-ACC-05: one change per 30 days; the first pick is free', () => {
    const changed = new Date('2026-11-01T00:00:00Z');
    expect(canChangeUsername(null, new Date())).toBe(true);
    expect(usernameChangeAllowedAt(null)).toBeNull();
    expect(canChangeUsername(changed, new Date('2026-11-30T23:59:59Z'))).toBe(false);
    expect(canChangeUsername(changed, new Date('2026-12-01T00:00:00Z'))).toBe(true);
    expect(isPreviousUsernameReserved(changed, new Date('2026-11-15T00:00:00Z'))).toBe(true);
    expect(isPreviousUsernameReserved(changed, new Date('2026-12-02T00:00:00Z'))).toBe(false);
    expect(isPreviousUsernameReserved(null, new Date())).toBe(false);
  });

  it('BR-ACC-04 display names', () => {
    expect(normalizeDisplayName('  Mei   Ling ')).toBe('Mei Ling');
    expect(normalizeDisplayName('')).toBeNull();
    expect(normalizeDisplayName('x'.repeat(41))).toBeNull();
    expect(defaultDisplayName('Siti', 'siti@example.com')).toBe('Siti');
    expect(defaultDisplayName(null, 'raj.k@example.com')).toBe('raj.k');
    expect(defaultDisplayName('  ', null)).toBe('BoLui user');
    expect(defaultDisplayName('x'.repeat(60), null)).toHaveLength(40);
  });

  it('friend codes and links never contain the email (BR-FRD-01)', () => {
    const code = generateFriendCode((n) => n - 1);
    expect(code).toHaveLength(8);
    expect([...code].every((c) => FRIEND_CODE_ALPHABET.includes(c))).toBe(true);
    expect(friendLink('ABCD2345')).toBe('bolui://friend/ABCD2345');
  });
});
