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

const DAY_MS = 24 * 60 * 60 * 1000;

/** BR-GRP-01: 1–40 characters after trimming; inner whitespace collapsed. Null = invalid. */
export function normalizeGroupName(input: string): string | null {
  const name = input.replace(/\s+/g, ' ').trim();
  return name.length >= 1 && name.length <= GROUP_NAME_MAX ? name : null;
}

/**
 * What people type or scan: "grp-7kq2", " GRP-7KQ2 " or just "7KQ2". Returns the canonical
 * GRP-XXXX form, or null when it cannot be a group code.
 */
export function normalizeGroupCode(input: string): string | null {
  const raw = input.trim().toUpperCase();
  const code = /^[A-Z0-9]{4}$/.test(raw) ? `GRP-${raw}` : raw;
  return GROUP_CODE_PATTERN.test(code) ? code : null;
}

/** BR-GRP-03: a join request expires 7 days after it was made. */
export function joinRequestExpiresAt(createdAt: Date): Date {
  return new Date(createdAt.getTime() + JOIN_REQUEST_EXPIRY_DAYS * DAY_MS);
}

export function isJoinRequestExpired(expiresAt: Date, now: Date): boolean {
  return now.getTime() >= expiresAt.getTime();
}

export type ApprovalProblem =
  'REQUEST_EXPIRED' | 'ALREADY_MEMBER' | 'GROUP_FULL' | 'GROUP_LIMIT_REACHED';

/** BR-GRP-03: why the owner cannot approve a join request now (null = can approve). */
export function approvalProblem(s: {
  expired: boolean;
  alreadyMember: boolean;
  memberCount: number;
  requesterGroupCount: number;
}): ApprovalProblem | null {
  if (s.expired) return 'REQUEST_EXPIRED';
  if (s.alreadyMember) return 'ALREADY_MEMBER';
  if (s.memberCount >= MAX_GROUP_MEMBERS) return 'GROUP_FULL';
  if (s.requesterGroupCount >= MAX_GROUPS_PER_USER) return 'GROUP_LIMIT_REACHED';
  return null;
}

/** BR-GRP-04: DELETE /groups/{id}/members/{userId} is a leave (self) or a removal (owner). */
export function removalKind(
  callerId: string,
  ownerId: string,
  targetId: string,
): 'leave' | 'remove' | 'forbidden' {
  if (callerId === targetId) return 'leave';
  return callerId === ownerId ? 'remove' : 'forbidden';
}

/**
 * BR-GRP-04 after a member left: a group with nobody left is deleted; when the owner left,
 * the earliest member becomes owner.
 */
export function afterLeave(
  members: MemberSince[],
  leavingUserId: string,
  ownerId: string,
): { deleteGroup: boolean; newOwnerId: string | null } {
  const rest = members.filter((m) => m.userId !== leavingUserId);
  if (rest.length === 0) return { deleteGroup: true, newOwnerId: null };
  if (leavingUserId !== ownerId) return { deleteGroup: false, newOwnerId: null };
  return { deleteGroup: false, newOwnerId: pickNextOwner(rest, leavingUserId) };
}

/** BR-GRP-05 notice text. */
export function removedNoticeText(groupName: string): string {
  return `You were removed from ${groupName}`;
}
