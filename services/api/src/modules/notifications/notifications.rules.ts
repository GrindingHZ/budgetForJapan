/**
 * Notification texts (spec 7.5) and their deep-link targets. Pure: no Nest, no TypeORM.
 * BR-PSH-02: a message is built only from the typed fields below, so raw notification text
 * can never reach the inbox. A post notification carries the amount and shop, which the post
 * shows anyway.
 */
import type { NotificationEvent } from '../users/entities/notification-setting.entity';

export type { NotificationEvent };

/** Spec 7.5 / Appendix A: at most one reaction notification per post per 10 minutes. */
export const REACTION_THROTTLE_MINUTES = 10;

/** Longest name or shop we put in a notification line (Android shows ~2 lines anyway). */
export const NAME_MAX = 60;

export const NOTIFICATION_TITLE = 'BoLui';

export const INBOX_RETENTION_DAYS = 30;

/** Without a cursor the inbox starts here, so a fresh install does not replay old alerts. */
export const INBOX_DEFAULT_WINDOW_HOURS = 24;

export const NOTIFICATION_TARGET_TYPES = ['post', 'group', 'friends', 'insight'] as const;
export type NotificationTargetType = (typeof NOTIFICATION_TARGET_TYPES)[number];

export interface NotificationPayloads {
  friend_request_received: { fromName: string; requestId: string };
  friend_request_accepted: { byName: string; userId: string };
  join_request: { requesterName: string; groupName: string; groupId: string; requestId: string };
  join_approved: { groupName: string; groupId: string };
  new_post: {
    authorName: string;
    amount: string;
    type: 'spent' | 'received';
    counterpartyName: string;
    postId: string;
  };
  reaction: { reactorName: string; othersCount: number; postId: string };
  /** month = YYYY-MM (MYT). */
  insight_ready: { month: string };
}

export type NotificationPayload<E extends NotificationEvent> = NotificationPayloads[E];

export interface NotificationTarget {
  type: NotificationTargetType;
  id: string;
}

export interface BuiltMessage {
  title: string;
  body: string;
  target: NotificationTarget;
}

const MONTH_NAMES = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/** "2026-11" -> "November 2026". Unknown shapes are returned unchanged. */
export function monthLabel(month: string): string {
  const m = /^(\d{4})-(0[1-9]|1[0-2])$/.exec(month);
  if (!m) return month;
  return `${MONTH_NAMES[Number(m[2]) - 1]} ${m[1]}`;
}

/** "1234.50" -> "RM 1,234.50" (the app's money format). */
export function formatRinggit(amount: string): string {
  const m = /^(-)?(\d+)\.(\d{2})$/.exec(amount.trim());
  if (!m) return `RM ${amount}`;
  const whole = m[2].replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return `${m[1] ? '-' : ''}RM ${whole}.${m[3]}`;
}

/** Collapses whitespace and cuts long names with an ellipsis. */
export function clip(value: string, max = NAME_MAX): string {
  const s = value.replace(/\s+/g, ' ').trim();
  return s.length <= max ? s : `${s.slice(0, max - 1).trimEnd()}…`;
}

/** Spec 7.5 text and the deep-link target for one event. */
export function buildMessage<E extends NotificationEvent>(
  event: E,
  payload: NotificationPayload<E>,
): BuiltMessage {
  const p = payload;
  const msg = (body: string, type: NotificationTargetType, id: string): BuiltMessage => ({
    title: NOTIFICATION_TITLE,
    body,
    target: { type, id },
  });
  switch (event) {
    case 'friend_request_received': {
      const x = p as NotificationPayloads['friend_request_received'];
      return msg(`${clip(x.fromName)} wants to be friends`, 'friends', x.requestId);
    }
    case 'friend_request_accepted': {
      const x = p as NotificationPayloads['friend_request_accepted'];
      return msg(`${clip(x.byName)} accepted your friend request`, 'friends', x.userId);
    }
    case 'join_request': {
      const x = p as NotificationPayloads['join_request'];
      return msg(`${clip(x.requesterName)} asked to join ${clip(x.groupName)}`, 'group', x.groupId);
    }
    case 'join_approved': {
      const x = p as NotificationPayloads['join_approved'];
      return msg(`You joined ${clip(x.groupName)}`, 'group', x.groupId);
    }
    case 'new_post': {
      const x = p as NotificationPayloads['new_post'];
      const prep = x.type === 'received' ? 'from' : 'at';
      return msg(
        `${clip(x.authorName)} shared a payment: ${formatRinggit(x.amount)} ${prep} ${clip(x.counterpartyName)}`,
        'post',
        x.postId,
      );
    }
    case 'reaction': {
      const x = p as NotificationPayloads['reaction'];
      const others =
        x.othersCount <= 0
          ? ''
          : ` and ${x.othersCount} ${x.othersCount === 1 ? 'other' : 'others'}`;
      return msg(`${clip(x.reactorName)}${others} reacted to your post`, 'post', x.postId);
    }
    case 'insight_ready': {
      const x = p as NotificationPayloads['insight_ready'];
      return msg(`Your ${monthLabel(x.month)} summary is ready`, 'insight', x.month);
    }
    default:
      throw new Error(`Unknown notification event: ${String(event)}`);
  }
}

/** Throttle key of an event, or null when the event is not throttled. */
export function throttleKey<E extends NotificationEvent>(
  event: E,
  payload: NotificationPayload<E>,
): string | null {
  if (event !== 'reaction') return null;
  return `reaction:${(payload as NotificationPayloads['reaction']).postId}`;
}

/** Recipients once, in order, without empty ids and without excluded users. */
export function uniqueRecipients(
  ids: readonly string[],
  exclude: readonly string[] = [],
): string[] {
  const skip = new Set(exclude);
  const out: string[] = [];
  for (const id of ids) {
    if (!id || skip.has(id)) continue;
    skip.add(id);
    out.push(id);
  }
  return out;
}
