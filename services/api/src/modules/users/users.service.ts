import { Injectable, Logger } from '@nestjs/common';
import { randomInt } from 'node:crypto';
import { AppError } from '../../common/errors/app-error';
import { Clock } from '../../common/time/clock';
import { ClerkGateway } from '../auth/clerk/clerk.gateway';
import { CategoriesService } from '../categories/categories.service';
import { MediaService } from '../media/media.service';
import {
  AccountDeletionDto,
  FriendCodeDto,
  MeDto,
  UpdateMeDto,
  UsernameAvailabilityDto,
  UserSearchResultDto,
  UserSummaryDto,
} from './dto/me.dto';
import { User } from './entities/user.entity';
import { UsersRepository } from './users.repository';
import {
  canChangeUsername,
  CURRENT_CONSENT_VERSION,
  defaultDisplayName,
  FRIEND_LINK_PREFIX,
  friendLink,
  generateFriendCode,
  isValidUsername,
  normalizeDisplayName,
  normalizeUsername,
  usernameChangeAllowedAt,
} from './users.rules';

export interface ClerkUserData {
  clerkUserId: string;
  email: string | null;
  firstName: string | null;
}

const DEV_CLERK_PREFIX = 'dev_';

@Injectable()
export class UsersService {
  private readonly logger = new Logger(UsersService.name);

  constructor(
    private readonly repo: UsersRepository,
    private readonly categories: CategoriesService,
    private readonly clerk: ClerkGateway,
    private readonly clock: Clock,
    private readonly media: MediaService,
  ) {}

  findById(id: string): Promise<User | null> {
    return this.repo.findById(id);
  }

  /** TR-AUT-02: X-Dev-User resolves a user by username; in dev a missing one is created. */
  async resolveDevUser(rawUsername: string): Promise<User> {
    const username = normalizeUsername(rawUsername);
    if (!isValidUsername(username))
      throw AppError.unauthenticated('X-Dev-User is not a valid username.');
    const existing = await this.repo.findByUsername(username);
    if (existing) return existing;
    return this.createUser({
      clerkUserId: `${DEV_CLERK_PREFIX}${username}`,
      email: null,
      displayName: username,
      username,
    });
  }

  /** Clerk-authenticated request: find by Clerk id, creating the row if the webhook is late. */
  async resolveClerkUser(clerkUserId: string): Promise<User> {
    const existing = await this.repo.findByClerkId(clerkUserId);
    if (existing) return existing;
    const profile = await this.clerk.getUser(clerkUserId);
    return this.createUser({
      clerkUserId,
      email: profile?.email ?? null,
      displayName: defaultDisplayName(profile?.firstName ?? null, profile?.email ?? null),
      username: null,
    });
  }

  /** Clerk webhook user.created / user.updated. */
  async upsertFromClerk(data: ClerkUserData): Promise<User> {
    const existing = await this.repo.findByClerkId(data.clerkUserId);
    if (!existing) {
      return this.createUser({
        clerkUserId: data.clerkUserId,
        email: data.email,
        displayName: defaultDisplayName(data.firstName, data.email),
        username: null,
      });
    }
    if (existing.email !== data.email) {
      await this.repo.update(existing.id, { email: data.email });
      existing.email = data.email;
    }
    return existing;
  }

  /** Clerk webhook user.deleted: start deletion (TC-AUTH-02). Returns false if unknown. */
  async markDeletingByClerkId(clerkUserId: string): Promise<boolean> {
    const user = await this.repo.findByClerkId(clerkUserId);
    if (!user) return false;
    await this.requestDeletion(user);
    return true;
  }

  private async createUser(values: {
    clerkUserId: string;
    email: string | null;
    displayName: string;
    username: string | null;
  }): Promise<User> {
    for (let attempt = 0; attempt < 5; attempt++) {
      try {
        return await this.repo.transaction(async (m) => {
          const user = await this.repo.insertIfMissing(
            { ...values, friendCode: generateFriendCode((n) => randomInt(n)), status: 'active' },
            m,
          );
          await this.categories.ensureDefaults(user.id, m);
          return user;
        });
      } catch (err) {
        // Friend code or username collision: retry with a new code / re-read.
        if (!isUniqueViolation(err)) throw err;
        const raced = await this.repo.findByClerkId(values.clerkUserId);
        if (raced) return raced;
        if (values.username && (await this.repo.findByUsername(values.username))) {
          throw new AppError('USERNAME_TAKEN', 'This username is taken.');
        }
      }
    }
    throw new Error('Could not create user');
  }

  async toMe(user: User): Promise<MeDto> {
    const allowedAt = usernameChangeAllowedAt(user.usernameChangedAt);
    return {
      id: user.id,
      username: user.username,
      displayName: user.displayName,
      email: user.email,
      usernameChangedAt: user.usernameChangedAt?.toISOString() ?? null,
      usernameChangeAllowedAt:
        allowedAt && allowedAt.getTime() > this.clock.now().getTime()
          ? allowedAt.toISOString()
          : null,
      consentVersion: user.consentVersion,
      consentAt: user.consentAt?.toISOString() ?? null,
      currentConsentVersion: CURRENT_CONSENT_VERSION,
      needsUsername: user.username === null,
      needsConsent: user.consentVersion === null,
      friendCode: user.friendCode,
      avatarUrl: await this.media.avatarUrl(user.avatarKey),
      status: user.status,
      createdAt: user.createdAt.toISOString(),
    };
  }

  /** PATCH /v1/me: BR-ACC-03/04/05 and consent (BR-PRV-01). */
  async updateMe(user: User, dto: UpdateMeDto): Promise<MeDto> {
    const now = this.clock.now();
    const changes: Partial<User> = {};

    if (dto.displayName !== undefined) {
      const name = normalizeDisplayName(dto.displayName);
      if (!name) {
        throw AppError.validation('Display name must be 1–40 characters.', {
          field: 'displayName',
        });
      }
      changes.displayName = name;
    }

    if (dto.username !== undefined) {
      const username = normalizeUsername(dto.username);
      if (!isValidUsername(username)) {
        throw AppError.validation(
          'Usernames are 3–20 characters: a–z, 0–9, _ and ., starting with a letter.',
          { field: 'username' },
        );
      }
      if (username !== user.username) {
        if (user.username !== null && !canChangeUsername(user.usernameChangedAt, now)) {
          throw new AppError(
            'USERNAME_CHANGE_TOO_SOON',
            'You can change your username once every 30 days.',
            { allowedAt: usernameChangeAllowedAt(user.usernameChangedAt)?.toISOString() },
          );
        }
        if (await this.repo.isUsernameTaken(username, user.id, now)) {
          throw new AppError('USERNAME_TAKEN', 'This username is taken.');
        }
        changes.username = username;
        if (user.username !== null) {
          changes.previousUsername = user.username;
          changes.usernameChangedAt = now;
        }
      }
    }

    if (dto.consentVersion !== undefined && dto.consentVersion !== user.consentVersion) {
      changes.consentVersion = dto.consentVersion;
      changes.consentAt = now;
    }

    if (Object.keys(changes).length > 0) {
      try {
        await this.repo.update(user.id, changes);
      } catch (err) {
        if (isUniqueViolation(err)) throw new AppError('USERNAME_TAKEN', 'This username is taken.');
        throw err;
      }
      Object.assign(user, changes);
    }
    return this.toMe(user);
  }

  async usernameAvailable(caller: User, raw: string): Promise<UsernameAvailabilityDto> {
    const username = normalizeUsername(raw);
    if (!isValidUsername(username)) return { username, available: false, reason: 'invalid' };
    if (username === caller.username) return { username, available: true, reason: null };
    const taken = await this.repo.isUsernameTaken(username, caller.id, this.clock.now());
    return { username, available: !taken, reason: taken ? 'taken' : null };
  }

  /** DELETE /v1/me (BR-ACC-08): marks the account; the account-deletion job does the rest. */
  async requestDeletion(user: User): Promise<AccountDeletionDto> {
    const at = user.deletionRequestedAt ?? this.clock.now();
    if (user.status !== 'deleting') {
      await this.repo.update(user.id, { status: 'deleting', deletionRequestedAt: at });
      user.status = 'deleting';
      user.deletionRequestedAt = at;
      this.logger.log({ userId: user.id }, 'Account deletion requested');
    }
    return { status: 'deleting', deletionRequestedAt: at.toISOString() };
  }

  async search(caller: User, raw: string): Promise<UserSearchResultDto> {
    const username = normalizeUsername(raw);
    if (!isValidUsername(username)) return { items: [], nextCursor: null };
    const found = await this.repo.searchByUsername(username, caller.id);
    return { items: found ? [await this.toSummary(found)] : [], nextCursor: null };
  }

  async toSummary(user: User): Promise<UserSummaryDto> {
    return {
      id: user.id,
      username: user.username ?? '',
      displayName: user.displayName,
      avatarUrl: await this.media.avatarUrl(user.avatarKey),
    };
  }

  /**
   * PUT /v1/me/avatar: the upload must be the caller's (avatars/{userId}/) and pass the same
   * HeadObject checks as post photos. The photo it replaces is deleted after the switch; if
   * that delete fails, cleanup-daily removes it as an orphan.
   */
  async setAvatar(user: User, rawKey: string): Promise<MeDto> {
    const key = rawKey.trim();
    await this.media.verifyAvatar(user.id, key);
    const old = user.avatarKey;
    if (old !== key) {
      await this.repo.update(user.id, { avatarKey: key });
      user.avatarKey = key;
      if (old) await this.deleteAvatarObject(old);
    }
    return this.toMe(user);
  }

  /** DELETE /v1/me/avatar: back to initials; the photo is deleted. Idempotent. */
  async removeAvatar(user: User): Promise<MeDto> {
    const old = user.avatarKey;
    if (old) {
      await this.repo.update(user.id, { avatarKey: null });
      user.avatarKey = null;
      await this.deleteAvatarObject(old);
    }
    return this.toMe(user);
  }

  private async deleteAvatarObject(key: string): Promise<void> {
    try {
      await this.media.deletePhoto(key);
    } catch (err) {
      this.logger.warn(
        { err: err instanceof Error ? err.message : String(err) },
        'Old profile photo not deleted; cleanup-daily will remove it',
      );
    }
  }

  /** Friend request target by username (exact, ignoring case) or friend code (BR-FRD-01). */
  async findActiveForFriendRequest(by: {
    username?: string;
    friendCode?: string;
  }): Promise<User | null> {
    if (by.username !== undefined) {
      const username = normalizeUsername(by.username);
      if (!isValidUsername(username)) return null;
      return this.repo.findActiveBy({ username });
    }
    if (by.friendCode !== undefined) {
      // The QR holds the link (bolui://friend/<code>); accept the link or the bare code.
      const friendCode = by.friendCode.trim().replace(FRIEND_LINK_PREFIX, '').toUpperCase();
      if (!/^[A-Z0-9]{4,16}$/.test(friendCode)) return null;
      return this.repo.findActiveBy({ friendCode });
    }
    return null;
  }

  /** Dev flavor sign-in list (TR-AUT-02); the route exists only with dev auth. */
  friendCode(user: User): FriendCodeDto {
    return { friendCode: user.friendCode, link: friendLink(user.friendCode) };
  }
}

export function isUniqueViolation(err: unknown): boolean {
  return (
    !!err &&
    typeof err === 'object' &&
    ((err as { code?: unknown }).code === '23505' ||
      (err as { driverError?: { code?: unknown } }).driverError?.code === '23505')
  );
}
