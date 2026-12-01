import type { CounterpartyClass, RuleKind } from './counterparty.js';

/**
 * Appendix C notification templates (same text as services/sim-worker/src/templates.ts) plus what
 * the phone's parser reads from each one: direction, the exact rule's kind and the capture
 * format. Only templates that make a payment are listed (no promotions or limit notices).
 */

export const APP_PACKAGES = {
  maybank: 'com.maybank2u.life',
  tng: 'my.com.tngdigital.ewallet',
  grab: 'com.grabtaxi.passenger',
  gwallet: 'com.google.android.apps.walletnfcrel',
  generic: 'dev.fakebank.generic',
} as const;
export type AppKey = keyof typeof APP_PACKAGES;

export interface PaymentTemplate {
  id: string;
  app: AppKey;
  /** Notification title; Google Wallet puts the shop there. */
  title: string;
  /** Notification body = the stored raw_notification_text. */
  text: string;
  type: 'spent' | 'received';
  kind: RuleKind;
  format: 'known' | 'unknown';
  /** The counterparty comes from this var ("merchant" or "name"), or is fixed. */
  counterparty: { var: 'merchant' | 'name' } | { fixed: string };
}

const T = (t: PaymentTemplate): PaymentTemplate => t;

export const TEMPLATES: Readonly<Record<string, PaymentTemplate>> = {
  maybank_spent_at: T({ id: 'maybank_spent_at', app: 'maybank', title: 'Maybank', text: 'You have SPENT RM {amount} AT {merchant}. View details', type: 'spent', kind: 'business', format: 'known', counterparty: { var: 'merchant' } }),
  maybank_payment_of: T({ id: 'maybank_payment_of', app: 'maybank', title: 'Maybank', text: 'Successful payment of RM {amount} to {merchant}. REF: QR{ref}.', type: 'spent', kind: 'merchantPayment', format: 'known', counterparty: { var: 'merchant' } }),
  maybank_m2u_paid: T({ id: 'maybank_m2u_paid', app: 'maybank', title: 'Maybank', text: 'M2U: You have successfully paid RM{amount} to {merchant}.', type: 'spent', kind: 'merchantPayment', format: 'known', counterparty: { var: 'merchant' } }),
  maybank_transferred: T({ id: 'maybank_transferred', app: 'maybank', title: 'Maybank', text: "You've transferred RM {amount} to {name}", type: 'spent', kind: 'person', format: 'known', counterparty: { var: 'name' } }),
  maybank_received_from: T({ id: 'maybank_received_from', app: 'maybank', title: 'Maybank', text: 'You have received RM {amount} from {name}.', type: 'received', kind: 'person', format: 'known', counterparty: { var: 'name' } }),
  maybank_atm: T({ id: 'maybank_atm', app: 'maybank', title: 'Maybank', text: 'You have withdrawn RM {amount} from an ATM.', type: 'spent', kind: null, format: 'known', counterparty: { fixed: 'ATM withdrawal' } }),
  tng_paid_to: T({ id: 'tng_paid_to', app: 'tng', title: "Touch 'n Go eWallet", text: 'You have paid RM{amount} to {merchant}.', type: 'spent', kind: 'merchantPayment', format: 'known', counterparty: { var: 'merchant' } }),
  tng_transfer_success: T({ id: 'tng_transfer_success', app: 'tng', title: "Touch 'n Go eWallet", text: 'Transfer Successful. RM {amount} has been successfully transferred to {name}.', type: 'spent', kind: 'person', format: 'known', counterparty: { var: 'name' } }),
  tng_received_from: T({ id: 'tng_received_from', app: 'tng', title: "Touch 'n Go eWallet", text: 'RM {amount} received from {name}.', type: 'received', kind: 'person', format: 'known', counterparty: { var: 'name' } }),
  tng_transferred_to_you: T({ id: 'tng_transferred_to_you', app: 'tng', title: "Touch 'n Go eWallet", text: '{NAME} has transferred RM {amount} to you. Tap here to check the transaction details.', type: 'received', kind: 'person', format: 'known', counterparty: { var: 'name' } }),
  // No TnG exact rule matches a reload: the generic rule reads it (format unknown, direction
  // unclear, the user confirmed Spent) and takes "to …" as the counterparty. Own transfer.
  tng_reload: T({ id: 'tng_reload', app: 'tng', title: "Touch 'n Go eWallet", text: "RM{amount} has been reloaded to your Touch 'n Go eWallet balance.", type: 'spent', kind: null, format: 'unknown', counterparty: { fixed: "your Touch 'n Go eWallet balance" } }),
  grab_paid: T({ id: 'grab_paid', app: 'grab', title: 'Grab', text: 'Payment of RM{amount} to {merchant} was successful.', type: 'spent', kind: 'business', format: 'known', counterparty: { var: 'merchant' } }),
  grab_ride: T({ id: 'grab_ride', app: 'grab', title: 'Grab', text: 'Your ride receipt: RM{amount} charged to GrabPay.', type: 'spent', kind: 'business', format: 'known', counterparty: { fixed: 'Grab' } }),
  gwallet_tap: T({ id: 'gwallet_tap', app: 'gwallet', title: '{merchant}', text: 'RM{amount} with Visa ••{last4}', type: 'spent', kind: 'business', format: 'known', counterparty: { var: 'merchant' } }),
};

export function getTemplate(id: string): PaymentTemplate {
  const t = TEMPLATES[id];
  if (!t) throw new Error(`unknown template "${id}"`);
  return t;
}

export interface RenderVars {
  amount: string;
  merchant?: string;
  name?: string;
  ref?: string;
  last4?: string;
}

function fill(src: string, vars: RenderVars): string {
  return src.replace(/\{([A-Za-z0-9_]+)\}/g, (_w, key: string) => {
    if (key === 'NAME') return (vars.name ?? '').toUpperCase();
    const v = (vars as unknown as Record<string, string | undefined>)[key];
    if (v === undefined) throw new Error(`template var "${key}" missing`);
    return v;
  });
}

export function render(t: PaymentTemplate, vars: RenderVars): { title: string; text: string } {
  return { title: fill(t.title, vars), text: fill(t.text, vars) };
}

/** The raw counterparty name the parser reads (before BR-CAP-07 cleaning). */
export function rawCounterparty(t: PaymentTemplate, vars: RenderVars): string {
  if ('fixed' in t.counterparty) return t.counterparty.fixed;
  const v = vars[t.counterparty.var];
  if (!v) throw new Error(`template ${t.id} needs var ${t.counterparty.var}`);
  // tng_transferred_to_you prints the name upper-cased.
  return t.id === 'tng_transferred_to_you' ? v.toUpperCase() : v;
}

export type ExpectedClass = CounterpartyClass;
