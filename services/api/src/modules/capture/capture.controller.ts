import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { RequiresConsent } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { CaptureService } from './capture.service';
import { ExtractRequestDto, ExtractResponseDto } from './dto/extract.dto';

@ApiTags('capture')
@ApiAuthed()
@RequiresConsent()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED' })
@Controller('capture')
export class CaptureController {
  constructor(private readonly capture: CaptureService) {}

  @Post('extract')
  @HttpCode(200)
  // TR-SEC-02: 30 extract calls per minute per user.
  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @ApiOperation({
    operationId: 'extractPayments',
    summary:
      'Read up to 20 masked payment notifications with one AI call (BR-AIX-01..04, TR-AI-14)',
  })
  @ApiOkResponse({ type: ExtractResponseDto })
  @ApiErrors({
    status: 503,
    codes: 'AI_UNAVAILABLE (no AI key, or the AI gave no answer; the app keeps its own reading)',
  })
  extract(@Body() dto: ExtractRequestDto): Promise<ExtractResponseDto> {
    return this.capture.extract(dto.items);
  }
}
