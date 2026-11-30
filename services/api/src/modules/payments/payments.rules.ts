import { isPositiveMoney } from '../../common/money/money.rules';

export const PAYMENT_TYPES = ['spent', 'received'] as const;
export type PaymentType = (typeof PAYMENT_TYPES)[number];

export const COUNTERPARTY_CLASSES = ['business', 'person', 'unknown'] as const;
export type CounterpartyClass = (typeof COUNTERPARTY_CLASSES)[number];

export const PAYMENT_SOURCES = ['notification', 'manual'] as const;
export type PaymentSource = (typeof PAYMENT_SOURCES)[number];

export const CAPTURE_FORMATS = ['known', 'unknown'] as const;
export type CaptureFormat = (typeof CAPTURE_FORMATS)[number];

export const CURRENCY = 'MYR';
export const RAW_TEXT_MAX = 4000;
export const COUNTERPARTY_NAME_MAX = 120;
export const COUNTERPARTY_KEY_MAX = 120;
export const NOTE_MAX = 500;

export interface PaymentShape {
  amount: string;
  currency: string;
  counterpartyName: string;
  counterpartyKey: string;
  rawNotificationText: string | null;
  note: string | null;
}

/** TR-SYN-12 checks that need no database. Returns problems (empty = valid). */
export function paymentProblems(p: PaymentShape): string[] {
  const problems: string[] = [];
  if (!isPositiveMoney(p.amount)) problems.push('amount must be > 0 with exactly 2 decimals');
  if (p.currency !== CURRENCY) problems.push('currency must be MYR');
  if (p.counterpartyName.length > COUNTERPARTY_NAME_MAX) {
    problems.push(`counterpartyName must be at most ${COUNTERPARTY_NAME_MAX} characters`);
  }
  if (p.counterpartyKey.length > COUNTERPARTY_KEY_MAX) {
    problems.push(`counterpartyKey must be at most ${COUNTERPARTY_KEY_MAX} characters`);
  }
  if (p.rawNotificationText !== null && p.rawNotificationText.length > RAW_TEXT_MAX) {
    problems.push(`rawNotificationText must be at most ${RAW_TEXT_MAX} characters`);
  }
  if (p.note !== null && p.note.length > NOTE_MAX) {
    problems.push(`note must be at most ${NOTE_MAX} characters`);
  }
  return problems;
}

/** Business payments feed the crowd directory (BR-KEY-03, TR-SYN-14). */
export function crowdKeysToRecompute(
  before: {
    counterpartyKey: string;
    type: PaymentType;
    counterpartyClass: CounterpartyClass;
  } | null,
  after: {
    counterpartyKey: string;
    type: PaymentType;
    counterpartyClass: CounterpartyClass;
  } | null,
): { counterpartyKey: string; type: PaymentType }[] {
  const out: { counterpartyKey: string; type: PaymentType }[] = [];
  const add = (
    k: { counterpartyKey: string; type: PaymentType; counterpartyClass: CounterpartyClass } | null,
  ) => {
    if (!k || k.counterpartyClass !== 'business' || k.counterpartyKey.length === 0) return;
    if (out.some((o) => o.counterpartyKey === k.counterpartyKey && o.type === k.type)) return;
    out.push({ counterpartyKey: k.counterpartyKey, type: k.type });
  };
  add(after);
  add(before);
  return out;
}
