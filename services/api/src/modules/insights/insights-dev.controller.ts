import { Controller, HttpCode, Param, Post } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/auth/auth.decorators';
import { ApiAuthed } from '../../common/dto/api-docs.decorators';
import { User } from '../users/entities/user.entity';
import { GenerateInsightsResultDto, InsightMonthParamDto } from './dto/insight.dto';
import { InsightsService } from './insights.service';

/**
 * Dev-only (spec 13.4): registered only through InsightsDevModule, which AppModule imports
 * only when AUTH_MODE=dev and NODE_ENV is not production.
 */
@ApiTags('dev')
@ApiAuthed()
@Controller('dev/insights')
export class InsightsDevController {
  constructor(private readonly insights: InsightsService) {}

  @Post(':month/generate')
  @HttpCode(200)
  @ApiOperation({
    operationId: 'devGenerateInsight',
    summary: 'Run the insight job for the caller now, replacing their insight for that month',
  })
  @ApiOkResponse({ type: GenerateInsightsResultDto })
  generate(
    @CurrentUser() user: User,
    @Param() p: InsightMonthParamDto,
  ): Promise<GenerateInsightsResultDto> {
    return this.insights.generateForMonth(p.month, { userIds: [user.id], overwrite: true });
  }
}
