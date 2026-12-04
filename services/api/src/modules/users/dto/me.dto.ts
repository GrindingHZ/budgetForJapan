import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class MeDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ type: String, nullable: true, example: 'meiling' })
  username!: string | null;

  @ApiProperty({ example: 'Mei Ling' })
  displayName!: string;

  @ApiProperty({ type: String, nullable: true, description: 'Visible only to the owner.' })
  email!: string | null;

  @ApiProperty({ type: String, format: 'date-time', nullable: true })
  usernameChangedAt!: string | null;

  @ApiProperty({
    type: String,
    format: 'date-time',
    nullable: true,
    description: 'Earliest time the username can change again (BR-ACC-05); null = now.',
  })
  usernameChangeAllowedAt!: string | null;

  @ApiProperty({ type: String, nullable: true })
  consentVersion!: string | null;

  @ApiProperty({ type: String, format: 'date-time', nullable: true })
  consentAt!: string | null;

  @ApiProperty({ description: 'Consent version the app must show (BR-PRV-01).', example: '1' })
  currentConsentVersion!: string;

  @ApiProperty({ description: 'True until the user picks a username (BR-ACC-03).' })
  needsUsername!: boolean;

  @ApiProperty({ description: 'True until the user agrees to the upload notice (BR-PRV-01).' })
  needsConsent!: boolean;

  @ApiProperty({ example: 'K7Q2MZ9D' })
  friendCode!: string;

  @ApiProperty({
    type: String,
    nullable: true,
    description: 'Profile photo, pre-signed GET valid 60 minutes; null = no photo (initials).',
  })
  avatarUrl!: string | null;

  @ApiProperty({ enum: ['active', 'deleting'] })
  status!: 'active' | 'deleting';

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;
}

export class UpdateMeDto {
  @ApiPropertyOptional({
    description: '3–20 of a–z, 0–9, _ and .; starts with a letter; any case (stored lower case).',
    example: 'meiling',
  })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  username?: string;

  @ApiPropertyOptional({ minLength: 1, maxLength: 40, example: 'Mei Ling' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  displayName?: string;

  @ApiPropertyOptional({
    description: 'Gives consent to the upload notice (BR-PRV-01).',
    example: '1',
  })
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(20)
  consentVersion?: string;
}

export class UsernameAvailableQueryDto {
  @ApiProperty({ description: 'Username to check, any case.' })
  @IsString()
  @MaxLength(40)
  u!: string;
}

export class UsernameAvailabilityDto {
  @ApiProperty({ description: 'Normalised (lower-case) username.' })
  username!: string;

  @ApiProperty()
  available!: boolean;

  @ApiProperty({ enum: ['invalid', 'taken'], nullable: true, type: String })
  reason!: 'invalid' | 'taken' | null;
}

export class UserSummaryDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ example: 'meiling' })
  username!: string;

  @ApiProperty({ example: 'Mei Ling' })
  displayName!: string;

  @ApiProperty({
    type: String,
    nullable: true,
    description: 'Profile photo, pre-signed GET valid 60 minutes; null = no photo (initials).',
  })
  avatarUrl!: string | null;
}

export class SetAvatarDto {
  @ApiProperty({
    example: 'avatars/0193f6b2-…/0193f6b3-….jpg',
    description: 'key from POST /v1/media/avatar, after the upload.',
  })
  @IsString()
  @MinLength(1)
  @MaxLength(200)
  photoKey!: string;
}

export class UserSearchQueryDto {
  @ApiProperty({ description: 'Exact username, any case (BR-FRD-01).' })
  @IsString()
  @MaxLength(40)
  username!: string;
}

export class UserSearchResultDto {
  @ApiProperty({ type: () => [UserSummaryDto], description: 'Zero or one user.' })
  items!: UserSummaryDto[];

  @ApiProperty({ type: String, nullable: true, description: 'Always null (exact search).' })
  nextCursor!: string | null;
}

export class FriendCodeDto {
  @ApiProperty({ example: 'K7Q2MZ9D' })
  friendCode!: string;

  @ApiProperty({ example: 'bolui://friend/K7Q2MZ9D', description: 'Link the QR code holds.' })
  link!: string;
}

export class AccountDeletionDto {
  @ApiProperty({ enum: ['deleting'] })
  status!: 'deleting';

  @ApiProperty({ format: 'date-time' })
  deletionRequestedAt!: string;
}

export class AccountResetDto {
  @ApiProperty({
    type: () => MeDto,
    description: 'The account after the reset: same username, display name and consent; no photo.',
  })
  me!: MeDto;

  @ApiProperty({ description: 'Stored photos deleted (post photos and profile photos).' })
  objectsDeleted!: number;

  @ApiProperty({ description: 'Owned groups handed over to the longest-standing member.' })
  groupsTransferred!: number;

  @ApiProperty({ description: 'Owned groups deleted because no one else was in them.' })
  groupsDeleted!: number;

  @ApiProperty({ format: 'date-time' })
  resetAt!: string;
}
