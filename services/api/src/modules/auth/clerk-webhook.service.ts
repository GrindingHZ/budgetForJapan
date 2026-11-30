import { Injectable, Logger } from '@nestjs/common';
import { Webhook } from 'svix';
import { AppConfig } from '../../config/app-config';
import { AppError } from '../../common/errors/app-error';
import { UsersService } from '../users/users.service';

interface ClerkEmail {
  id: string;
  email_address: string;
}

export interface ClerkWebhookEvent {
  type: string;
  data: {
    id?: string;
    first_name?: string | null;
    email_addresses?: ClerkEmail[];
    primary_email_address_id?: string | null;
    deleted?: boolean;
  };
}

export type WebhookOutcome = 'upserted' | 'deletion_started' | 'ignored';

/** Clerk webhooks verified with svix (TC-AUTH-02). */
@Injectable()
export class ClerkWebhookService {
  private readonly logger = new Logger(ClerkWebhookService.name);

  constructor(
    private readonly config: AppConfig,
    private readonly users: UsersService,
  ) {}

  /** Throws 400 VALIDATION_FAILED for a missing or bad signature. */
  verify(
    rawBody: Buffer | undefined,
    headers: Record<string, string | undefined>,
  ): ClerkWebhookEvent {
    const secret = this.config.clerk.webhookSecret;
    if (!secret || !rawBody) throw AppError.validation('Invalid webhook signature.');
    try {
      const wh = new Webhook(secret);
      return wh.verify(rawBody.toString('utf8'), {
        'svix-id': headers['svix-id'] ?? '',
        'svix-timestamp': headers['svix-timestamp'] ?? '',
        'svix-signature': headers['svix-signature'] ?? '',
      }) as ClerkWebhookEvent;
    } catch {
      throw AppError.validation('Invalid webhook signature.');
    }
  }

  async handle(event: ClerkWebhookEvent): Promise<WebhookOutcome> {
    const id = event.data.id;
    if (!id) return 'ignored';
    switch (event.type) {
      case 'user.created':
      case 'user.updated': {
        const emails = event.data.email_addresses ?? [];
        const primary =
          emails.find((e) => e.id === event.data.primary_email_address_id) ?? emails[0];
        await this.users.upsertFromClerk({
          clerkUserId: id,
          email: primary?.email_address ?? null,
          firstName: event.data.first_name ?? null,
        });
        return 'upserted';
      }
      case 'user.deleted': {
        const found = await this.users.markDeletingByClerkId(id);
        this.logger.log({ found }, 'Clerk user.deleted received');
        return found ? 'deletion_started' : 'ignored';
      }
      default:
        return 'ignored';
    }
  }
}
