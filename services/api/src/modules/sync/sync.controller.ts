import { Body, Controller, Get, HttpCode, Post, Query } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { CurrentUser, RequiresConsent } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { User } from '../users/entities/user.entity';
import {
  SyncPullQueryDto,
  SyncPullResponseDto,
  SyncPushDto,
  SyncPushResponseDto,
} from './dto/sync.dto';
import { SyncService } from './sync.service';

@ApiTags('sync')
@ApiAuthed()
@RequiresConsent()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED' })
@Controller('sync')
export class SyncController {
  constructor(private readonly sync: SyncService) {}

  @Post('push')
  @HttpCode(200)
  // TR-SEC-02: 30 pushes per minute per user.
  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @ApiOperation({
    operationId: 'syncPush',
    summary: 'Push up to 200 changes; each is applied, stale or rejected (TR-SYN-10..12)',
  })
  @ApiOkResponse({ type: SyncPushResponseDto })
  @ApiErrors({ status: 413, codes: 'PAYLOAD_TOO_LARGE (over 5 MB)' })
  push(@CurrentUser() user: User, @Body() dto: SyncPushDto): Promise<SyncPushResponseDto> {
    return this.sync.push(user, dto);
  }

  @Get('pull')
  @ApiOperation({
    operationId: 'syncPull',
    summary: 'Pull changes after a cursor, up to 500 per page (TR-SYN-13, TR-SYN-06)',
  })
  @ApiOkResponse({ type: SyncPullResponseDto })
  pull(@CurrentUser() user: User, @Query() q: SyncPullQueryDto): Promise<SyncPullResponseDto> {
    return this.sync.pull(user, q);
  }
}
