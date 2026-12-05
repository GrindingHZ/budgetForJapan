import { Body, Controller, Get, HttpCode, Post, Query } from '@nestjs/common';
import { ApiNoContentResponse, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { CurrentUser, RequiresConsent } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { Clock } from '../../common/time/clock';
import { User } from '../users/entities/user.entity';
import { CaptureService } from './capture.service';
import { CaptureTemplatesService } from './capture-templates.service';
import { ExtractRequestDto, ExtractResponseDto } from './dto/extract.dto';
import {
  CaptureTemplatesResponseDto,
  FeedbackRequestDto,
  TemplatesQueryDto,
} from './dto/templates.dto';

@ApiTags('capture')
@ApiAuthed()
@RequiresConsent()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED' })
@Controller('capture')
export class CaptureController {
  constructor(
    private readonly capture: CaptureService,
    private readonly templates: CaptureTemplatesService,
    private readonly clock: Clock,
  ) {}

  @Post('extract')
  @HttpCode(200)
  // TR-SEC-02: 30 extract calls per minute per user.
  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @ApiOperation({
    operationId: 'extractPayments',
    summary:
      'Read up to 20 masked payment notifications: learned templates first, the rest with one AI call (BR-AIX-01..04, TR-AI-14, ADR 0025)',
  })
  @ApiOkResponse({ type: ExtractResponseDto })
  @ApiErrors({
    status: 503,
    codes:
      'AI_UNAVAILABLE (no AI key, or the AI gave no answer, and no template answered; the app keeps its own reading)',
  })
  extract(@CurrentUser() user: User, @Body() dto: ExtractRequestDto): Promise<ExtractResponseDto> {
    return this.capture.extract(user.id, dto.items);
  }

  @Get('templates')
  @ApiOperation({
    operationId: 'listCaptureTemplates',
    summary: 'Trusted and rejected notification templates changed since a time (ADR 0025)',
  })
  @ApiOkResponse({ type: CaptureTemplatesResponseDto })
  async listTemplates(@Query() q: TemplatesQueryDto): Promise<CaptureTemplatesResponseDto> {
    // Taken before the read, so nothing changed during it is missed next time.
    const serverTime = this.clock.now().toISOString();
    const { templates, promoChannels } = await this.templates.published(
      q.since ? new Date(q.since) : null,
    );
    return {
      serverTime,
      templates: templates.map((t) => ({
        id: t.id,
        app: t.app,
        title: t.title,
        body: t.body,
        status: t.status,
        isPayment: t.isPayment,
        type: t.type,
        counterpartyKind: t.counterpartyKind,
        categoryId: t.categoryId,
        amountIndex: t.amountIndex,
        updatedAt: t.updatedAt.toISOString(),
      })),
      promoChannels,
    };
  }

  @Post('feedback')
  @HttpCode(204)
  @ApiOperation({
    operationId: 'sendCaptureFeedback',
    summary: 'Votes on templates: the card was saved or swiped "Not a payment" (ADR 0025)',
  })
  @ApiNoContentResponse()
  async feedback(@CurrentUser() user: User, @Body() dto: FeedbackRequestDto): Promise<void> {
    await this.templates.feedback(dto.items, this.templates.voterHash(user.id));
  }
}
