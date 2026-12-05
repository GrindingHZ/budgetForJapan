import { Controller, Get, HttpCode, Param, Post, Query } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { CurrentUser, RequiresConsent } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { PageQueryDto } from '../../common/pagination/cursor';
import { User } from '../users/entities/user.entity';
import {
  GenerateInsightsResultDto,
  InsightDto,
  InsightListDto,
  InsightMonthParamDto,
} from './dto/insight.dto';
import { GENERATE_LIMIT, InsightsService } from './insights.service';

@ApiTags('insights')
@ApiAuthed()
@RequiresConsent()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED' })
@Controller('insights')
export class InsightsController {
  constructor(private readonly insights: InsightsService) {}

  @Get()
  @ApiOperation({
    operationId: 'listInsights',
    summary: 'Months with a stored insight, newest first',
  })
  @ApiOkResponse({ type: InsightListDto })
  list(@CurrentUser() user: User, @Query() q: PageQueryDto): Promise<InsightListDto> {
    return this.insights.list(user.id, q.cursor, q.limit);
  }

  @Get(':month')
  @ApiOperation({
    operationId: 'getInsight',
    summary: 'One month: stored summary and live recalculated facts (BR-INS-05/06)',
  })
  @ApiOkResponse({ type: InsightDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND (no insight for that month)' })
  get(@CurrentUser() user: User, @Param() p: InsightMonthParamDto): Promise<InsightDto> {
    return this.insights.getMonth(user.id, p.month);
  }

  @Post(':month/generate')
  @HttpCode(200)
  @Throttle({ default: GENERATE_LIMIT })
  @ApiOperation({
    operationId: 'generateMyInsight',
    summary:
      "Write the caller's insight for a past or the current month again now, replacing the " +
      'stored one (15 calls per hour). A month without counted payments writes nothing.',
  })
  @ApiOkResponse({ type: GenerateInsightsResultDto })
  @ApiErrors(
    { status: 400, codes: 'VALIDATION_FAILED (bad or future month)' },
    {
      status: 503,
      codes: 'AI_UNAVAILABLE (the AI gave no valid summary; the stored insight is kept)',
    },
  )
  generate(
    @CurrentUser() user: User,
    @Param() p: InsightMonthParamDto,
  ): Promise<GenerateInsightsResultDto> {
    return this.insights.generateMine(user.id, p.month);
  }
}
