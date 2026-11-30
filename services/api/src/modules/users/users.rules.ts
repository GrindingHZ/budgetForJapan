import { DAY_MS } from '../../common/time/time.rules';

/** BR-ACC-03: 3–20 characters from a–z, 0–9, _ and .; starts with a letter. */
export const USERNAME_PATTERN = /^[a-z][a-z0-9_.]{2,19}$/;
export const USERNAME_CHANGE_DAYS = 30;
export const DISPLAY_NAME_MAX = 40;
/** Consent text version the app shows at first sign-in (BR-PRV-01). */
export const CURRENT_CONSENT_VERSION = '1';

/** Friend codes avoid look-alike characters, like group codes. */
export const FRIEND_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export const FRIEND_CODE_LENGTH = 8;
/** Deep link the QR holds (BR-FRD-01). Never contains the email. */
export const FRIEND_LINK_PREFIX = 'bolui://friend/';

/** Usernames are unique ignoring case and stored in lower case. */
export function normalizeUsername(input: string): string {
  return input.trim().toLowerCase();
}

export function isValidUsername(normalized: string): boolean {
  return USERNAME_PATTERN.test(normalized);
}

/** BR-ACC-05: the username may change at most once every 30 days. The first pick is free. */
export function usernameChangeAllowedAt(usernameChangedAt: Date | null): Date | null {
  return usernameChangedAt
    ? new Date(usernameChangedAt.getTime() + USERNAME_CHANGE_DAYS * DAY_MS)
    : null;
}

export function canChangeUsername(usernameChangedAt: Date | null, now: Date): boolean {
  const allowedAt = usernameChangeAllowedAt(usernameChangedAt);
  return allowedAt === null || now.getTime() >= allowedAt.getTime();
}

/** BR-ACC-05: an old username stays reserved for 30 days after it was given up. */
export function isPreviousUsernameReserved(changedAt: Date | null, now: Date): boolean {
  return changedAt !== null && now.getTime() < changedAt.getTime() + USERNAME_CHANGE_DAYS * DAY_MS;
}

/** BR-ACC-04: 1–40 characters after trimming. */
export function normalizeDisplayName(input: string): string | null {
  const name = input.trim().replace(/\s+/g, ' ');
  return name.length >= 1 && name.length <= DISPLAY_NAME_MAX ? name : null;
}

/** BR-ACC-04 default: the first name, else the part of the email before @, else "BoLui user". */
export function defaultDisplayName(firstName: string | null, email: string | null): string {
  const candidates = [firstName, email ? email.split('@')[0] : null];
  for (const c of candidates) {
    const name = c ? normalizeDisplayName(c.slice(0, DISPLAY_NAME_MAX)) : null;
    if (name) return name;
  }
  return 'BoLui user';
}

/** `randomIndex(n)` returns an integer in [0, n). */
export function generateFriendCode(randomIndex: (n: number) => number): string {
  let s = '';
  for (let i = 0; i < FRIEND_CODE_LENGTH; i++) {
    s += FRIEND_CODE_ALPHABET[randomIndex(FRIEND_CODE_ALPHABET.length)];
  }
  return s;
}

export function friendLink(friendCode: string): string {
  return `${FRIEND_LINK_PREFIX}${friendCode}`;
}
