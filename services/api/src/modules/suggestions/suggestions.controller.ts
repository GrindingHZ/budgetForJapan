import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { RequiresConsent } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { LookupRequestDto, LookupResponseDto } from './dto/lookup.dto';
import { SuggestionsService } from './suggestions.service';

@ApiTags('suggestions')
@ApiAuthed()
@RequiresConsent()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED' })
@Controller('suggestions')
export class SuggestionsController {
  constructor(private readonly suggestions: SuggestionsService) {}

  @Post('lookup')
  @HttpCode(200)
  @ApiOperation({
    operationId: 'lookupSuggestions',
    summary:
      'Crowd directory and AI guess for up to 50 business keys (BR-CRD-02, BR-AIG-01..05). ' +
      'AI failures give ai: null, never an error.',
  })
  @ApiOkResponse({ type: LookupResponseDto })
  async lookup(@Body() dto: LookupRequestDto): Promise<LookupResponseDto> {
    return { results: await this.suggestions.lookup(dto.items) };
  }
}
