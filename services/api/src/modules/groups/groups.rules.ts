/** Group rules shared by the groups module (P5) and account deletion (BR-GRP, BR-ACC-08). */

export const MAX_GROUPS_PER_USER = 5;
export const MAX_GROUP_MEMBERS = 10;
export const JOIN_REQUEST_EXPIRY_DAYS = 7;
export const GROUP_NAME_MAX = 40;

/** A–Z and 2–9 without O, I, 0, 1 (BR-GRP-02). */
export const GROUP_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export const GROUP_CODE_PATTERN = /^GRP-[A-HJ-NP-Z2-9]{4}$/;

/** `randomIndex(n)` returns an integer in [0, n); inject crypto.randomInt in production. */
export function generateGroupCode(randomIndex: (n: number) => number): string {
  let s = '';
  for (let i = 0; i < 4; i++) s += GROUP_CODE_ALPHABET[randomIndex(GROUP_CODE_ALPHABET.length)];
  return `GRP-${s}`;
}

export interface MemberSince {
  userId: string;
  joinedAt: Date;
}

/**
 * BR-GRP-04 / BR-ACC-08: when the owner leaves, the member who joined earliest becomes owner
 * (ties by user id, so the result is stable). Null when nobody else is left.
 */
export function pickNextOwner(members: MemberSince[], leavingUserId: string): string | null {
  const rest = members
    .filter((m) => m.userId !== leavingUserId)
    .sort(
      (a, b) => a.joinedAt.getTime() - b.joinedAt.getTime() || a.userId.localeCompare(b.userId),
    );
  return rest[0]?.userId ?? null;
}
