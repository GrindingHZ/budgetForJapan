import { Logger } from '@nestjs/common';
import type { App } from 'firebase-admin/app';
import type { Messaging, TokenMessage } from 'firebase-admin/messaging';
import { isInvalidTokenCode } from './notifications.rules';

/** One push to one device token. No title/body = data-only message (e.g. {type: "sync"}). */
export interface PushMessage {
  token: string;
  title?: string;
  body?: string;
  data: Record<string, string>;
}

export interface PushResult {
  token: string;
  ok: boolean;
  /** FCM says the token is dead: the caller removes it (TC-PSH-03). */
  invalidToken: boolean;
  errorCode?: string;
}

/**
 * Push transport behind an interface: FcmPushSender with FCM_SERVICE_ACCOUNT_JSON, otherwise
 * LogPushSender (local, CI, e2e), so the API runs without a Firebase project (BRIEF).
 */
export abstract class PushSender {
  abstract readonly enabled: boolean;
  abstract send(messages: PushMessage[]): Promise<PushResult[]>;
}

/** FCM allows 500 messages per sendEach call. */
const FCM_BATCH = 500;

export class FcmPushSender extends PushSender {
  readonly enabled = true;

  constructor(private readonly messaging: Pick<Messaging, 'sendEach'>) {
    super();
  }

  /** Builds the Firebase app from the service account JSON (spec 13.11). */
  static fromServiceAccountJson(json: string): FcmPushSender {
    // Loaded lazily: firebase-admin is only needed when push is configured.
    /* eslint-disable @typescript-eslint/no-require-imports */
    const appMod = require('firebase-admin/app') as typeof import('firebase-admin/app');
    const msgMod = require('firebase-admin/messaging') as typeof import('firebase-admin/messaging');
    /* eslint-enable @typescript-eslint/no-require-imports */
    const account = JSON.parse(json) as Record<string, string>;
    const app: App = appMod.initializeApp(
      { credential: appMod.cert(account), projectId: account.project_id },
      `bolui-push-${Date.now()}`,
    );
    return new FcmPushSender(msgMod.getMessaging(app));
  }

  async send(messages: PushMessage[]): Promise<PushResult[]> {
    const results: PushResult[] = [];
    for (let i = 0; i < messages.length; i += FCM_BATCH) {
      const batch = messages.slice(i, i + FCM_BATCH);
      const fcm: TokenMessage[] = batch.map((m) => ({
        token: m.token,
        data: m.data,
        ...(m.title !== undefined || m.body !== undefined
          ? { notification: { title: m.title, body: m.body } }
          : {}),
        android: { priority: m.title === undefined ? 'normal' : 'high' },
      }));
      const res = await this.messaging.sendEach(fcm);
      res.responses.forEach((r, j) => {
        const code = r.error?.code;
        results.push({
          token: batch[j].token,
          ok: r.success,
          invalidToken: !r.success && isInvalidTokenCode(code),
          ...(code ? { errorCode: code } : {}),
        });
      });
    }
    return results;
  }
}

/**
 * Log-only sender when FCM is not configured. Records every message so tests can assert on
 * receivers (TC-PSH-01/02); tokens in `invalidTokens` answer like FCM's "not registered".
 */
export class LogPushSender extends PushSender {
  readonly enabled = false;
  private readonly logger = new Logger('LogPushSender');
  readonly sent: PushMessage[] = [];
  readonly invalidTokens = new Set<string>();

  async send(messages: PushMessage[]): Promise<PushResult[]> {
    return messages.map((m) => {
      if (this.invalidTokens.has(m.token)) {
        return {
          token: m.token,
          ok: false,
          invalidToken: true,
          errorCode: 'messaging/registration-token-not-registered',
        };
      }
      this.sent.push(m);
      this.logger.debug({ type: m.data.type, id: m.data.id }, 'push (log only)');
      return { token: m.token, ok: true, invalidToken: false };
    });
  }

  /** Messages sent to one token. */
  sentTo(token: string): PushMessage[] {
    return this.sent.filter((m) => m.token === token);
  }

  clear(): void {
    this.sent.length = 0;
    this.invalidTokens.clear();
  }
}
