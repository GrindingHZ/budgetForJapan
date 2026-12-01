import { Controller, Get, Param, Query } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser, RequiresProfile } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { IdParamDto } from '../../common/dto/params.dto';
import { User } from '../users/entities/user.entity';
import { LeaderboardDto, LeaderboardQueryDto } from './dto/leaderboard.dto';
import { LeaderboardService } from './leaderboard.service';

@ApiTags('leaderboard')
@ApiAuthed()
@RequiresProfile()
@Controller('groups')
export class LeaderboardController {
  constructor(private readonly leaderboard: LeaderboardService) {}

  @Get(':id/leaderboard')
  @ApiOperation({
    operationId: 'getLeaderboard',
    summary: 'Monthly group leaderboard, Total or a category tab (section 8, members only)',
  })
  @ApiOkResponse({ type: LeaderboardDto })
  @ApiErrors(
    { status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' },
    { status: 404, codes: 'NOT_FOUND (not a member)' },
  )
  get(
    @CurrentUser() user: User,
    @Param() p: IdParamDto,
    @Query() q: LeaderboardQueryDto,
  ): Promise<LeaderboardDto> {
    return this.leaderboard.get(user.id, p.id, q.month, q.tab);
  }
}
