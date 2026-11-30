import { Module } from '@nestjs/common';
import { ClerkAuthGuard, DevAuthGuard, GlobalAuthGuard } from '../../common/guards/auth.guards';
import { UsersModule } from '../users/users.module';
import { ClerkWebhookController } from './clerk-webhook.controller';
import { ClerkWebhookService } from './clerk-webhook.service';

/** Guard wiring (Clerk + dev behind one global guard) and the Clerk webhook. */
@Module({
  imports: [UsersModule],
  controllers: [ClerkWebhookController],
  providers: [ClerkWebhookService, ClerkAuthGuard, DevAuthGuard, GlobalAuthGuard],
  exports: [GlobalAuthGuard, ClerkAuthGuard, DevAuthGuard],
})
export class AuthModule {}
