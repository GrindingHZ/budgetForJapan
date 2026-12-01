import { Controller, HttpCode, Post, Req } from '@nestjs/common';
import { ApiHeader, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { SkipThrottle } from '@nestjs/throttler';
import type { Request } from 'express';
import { Public } from '../../common/auth/auth.decorators';
import { ApiErrors } from '../../common/dto/api-docs.decorators';
import { ClerkWebhookService } from './clerk-webhook.service';
import { WebhookResultDto } from './dto/webhook.dto';

@ApiTags('webhooks')
@Controller('webhooks')
export class ClerkWebhookController {
  constructor(private readonly webhooks: ClerkWebhookService) {}

  @Post('clerk')
  @Public()
  @SkipThrottle()
  @HttpCode(200)
  @ApiOperation({
    operationId: 'clerkWebhook',
    summary: 'Clerk user.created / user.updated / user.deleted (svix signature, no user auth)',
  })
  @ApiHeader({ name: 'svix-id', required: true })
  @ApiHeader({ name: 'svix-timestamp', required: true })
  @ApiHeader({ name: 'svix-signature', required: true })
  @ApiOkResponse({ type: WebhookResultDto })
  @ApiErrors({ status: 400, codes: 'VALIDATION_FAILED (bad signature)' })
  async clerk(@Req() req: Request & { rawBody?: Buffer }): Promise<WebhookResultDto> {
    const h = (name: string) => {
      const v = req.headers[name];
      return Array.isArray(v) ? v[0] : v;
    };
    const event = this.webhooks.verify(req.rawBody, {
      'svix-id': h('svix-id'),
      'svix-timestamp': h('svix-timestamp'),
      'svix-signature': h('svix-signature'),
    });
    return { result: await this.webhooks.handle(event) };
  }
}
