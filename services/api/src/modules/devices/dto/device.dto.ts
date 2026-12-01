import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, Matches, MaxLength, MinLength, ValidateIf } from 'class-validator';

export const DEVICE_ID_PATTERN = /^[A-Za-z0-9_-]{8,64}$/;

export class DeviceIdParamDto {
  @ApiProperty({ description: 'Client device id (UUID or 8–64 of A–Z a–z 0–9 _ -).' })
  @Matches(DEVICE_ID_PATTERN)
  deviceId!: string;
}

export class PutDeviceDto {
  @ApiPropertyOptional({
    type: String,
    nullable: true,
    description: 'FCM token; null when the build has no Firebase project.',
  })
  @IsOptional()
  @ValidateIf((_o, v) => v !== null)
  @IsString()
  @MinLength(1)
  @MaxLength(4096)
  fcmToken?: string | null;

  @ApiPropertyOptional({ example: '12', description: 'App versionCode.' })
  @IsOptional()
  @IsString()
  @MaxLength(32)
  appVersion?: string;
}

export class DeviceDto {
  @ApiProperty()
  deviceId!: string;

  @ApiProperty({ description: 'Whether an FCM token is registered (the token is not echoed).' })
  pushEnabled!: boolean;

  @ApiProperty({ type: String, nullable: true })
  appVersion!: string | null;

  @ApiProperty({ format: 'date-time' })
  lastSeenAt!: string;
}
