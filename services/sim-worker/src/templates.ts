import type { AppKey } from './apps.js';

/**
 * Appendix C notification templates (TR-SIM-04). Placeholders:
 *   {amount}   money string with 2 decimals, e.g. "12.50" (never a float)
 *   {merchant} business name
 *   {name}     person name as given; {NAME} is the same name upper-cased
 *   {ref}      payment reference (default "123456")
 *   {last4}    card last 4 digits (default "1234")
 * Grab and Google Wallet formats are assumptions until real samples are captured.
 */
export interface Template {
  id: string;
  app: AppKey;
  title: string;
  text: string;
  expected: string;
  assumed?: boolean;
}

const MAYBANK_TITLE = 'Maybank';
const TNG_TITLE = "Touch 'n Go eWallet";
const GRAB_TITLE = 'Grab';
const GENERIC_TITLE = 'Generic Bank';

export const TEMPLATES: readonly Template[] = [
  { id: 'maybank_spent_at', app: 'maybank', title: MAYBANK_TITLE, text: 'You have SPENT RM {amount} AT {merchant}. View details', expected: 'Spent, business' },
  { id: 'maybank_payment_of', app: 'maybank', title: MAYBANK_TITLE, text: 'Successful payment of RM {amount} to {merchant}. REF: QR{ref}.', expected: 'Spent' },
  { id: 'maybank_m2u_paid', app: 'maybank', title: MAYBANK_TITLE, text: 'M2U: You have successfully paid RM{amount} to {merchant}.', expected: 'Spent' },
  { id: 'maybank_transferred', app: 'maybank', title: MAYBANK_TITLE, text: "You've transferred RM {amount} to {name}", expected: 'Spent, person' },
  { id: 'maybank_received_from', app: 'maybank', title: MAYBANK_TITLE, text: 'You have received RM {amount} from {name}.', expected: 'Received' },
  { id: 'maybank_atm', app: 'maybank', title: MAYBANK_TITLE, text: 'You have withdrawn RM {amount} from an ATM.', expected: 'Spent "ATM withdrawal"' },
  { id: 'maybank_limit_info', app: 'maybank', title: MAYBANK_TITLE, text: 'Your new transfer limit of RM 5000.00 for Interbank Transfer will be reflected after 12 hour(s). Not you? Call Maybank now.', expected: 'Card (not a payment)' },
  { id: 'tng_paid_to', app: 'tng', title: TNG_TITLE, text: 'You have paid RM{amount} to {merchant}.', expected: 'Spent' },
  { id: 'tng_transfer_success', app: 'tng', title: TNG_TITLE, text: 'Transfer Successful. RM {amount} has been successfully transferred to {name}.', expected: 'Spent, person' },
  { id: 'tng_received_from', app: 'tng', title: TNG_TITLE, text: 'RM {amount} received from {name}.', expected: 'Received, person' },
  { id: 'tng_transferred_to_you', app: 'tng', title: TNG_TITLE, text: '{NAME} has transferred RM {amount} to you. Tap here to check the transaction details.', expected: 'Received, person' },
  { id: 'tng_reload', app: 'tng', title: TNG_TITLE, text: "RM{amount} has been reloaded to your Touch 'n Go eWallet balance.", expected: 'Own transfer' },
  { id: 'tng_promo_gold', app: 'tng', title: TNG_TITLE, text: 'Harga emas turun hari ini. Miliki emas mulai RM10 saja dengan TNG eWallet!', expected: 'Card (not a payment)' },
  { id: 'grab_paid', app: 'grab', title: GRAB_TITLE, text: 'Payment of RM{amount} to {merchant} was successful.', expected: 'Spent, business', assumed: true },
  { id: 'grab_ride', app: 'grab', title: GRAB_TITLE, text: 'Your ride receipt: RM{amount} charged to GrabPay.', expected: 'Spent "Grab", transport', assumed: true },
  // Google Wallet: the merchant is the notification title, the body carries amount and card.
  { id: 'gwallet_tap', app: 'gwallet', title: '{merchant}', text: 'RM{amount} with Visa ••{last4}', expected: 'Spent, shop from title', assumed: true },
  { id: 'generic_credited', app: 'generic', title: GENERIC_TITLE, text: 'RM {amount} credited to your wallet.', expected: 'Received, unknown format' },
  { id: 'generic_ambiguous', app: 'generic', title: GENERIC_TITLE, text: 'Refund for payment RM {amount} is on the way.', expected: 'Direction unclear' },
];

const DEFAULT_VARS: Readonly<Record<string, string>> = { ref: '123456', last4: '1234' };

const AMOUNT_RE = /^(?:\d{1,3}(?:,\d{3})+|\d+)\.\d{2}$/;
const PLACEHOLDER_RE = /\{([A-Za-z0-9_]+)\}/g;

export class TemplateError extends Error {
  constructor(
    message: string,
    readonly code: 'UNKNOWN_TEMPLATE' | 'WRONG_APP' | 'MISSING_VAR' | 'INVALID_VAR',
  ) {
    super(message);
    this.name = 'TemplateError';
  }
}

export type Vars = Record<string, unknown>;

export interface Rendered {
  template: string;
  app: AppKey;
  title: string;
  text: string;
}

export function findTemplate(id: string): Template | undefined {
  return TEMPLATES.find((t) => t.id === id);
}

/** Placeholder names (canonical, lower-case) a template needs. */
export function placeholders(template: Template): string[] {
  const names = new Set<string>();
  for (const src of [template.title, template.text]) {
    for (const m of src.matchAll(PLACEHOLDER_RE)) {
      const raw = m[1] ?? '';
      names.add(raw === 'NAME' ? 'name' : raw);
    }
  }
  return [...names];
}

/** Variables the caller must give (those without a default). */
export function requiredVars(template: Template): string[] {
  return placeholders(template).filter((n) => !(n in DEFAULT_VARS));
}

function stringVar(vars: Vars, key: string): string | undefined {
  const value = vars[key];
  if (value === undefined || value === null) return DEFAULT_VARS[key];
  if (typeof value !== 'string') {
    // Money is never a float (BRIEF): YAML `12.50` would silently become 12.5.
    throw new TemplateError(`var "${key}" must be a string (quote it, e.g. "12.50")`, 'INVALID_VAR');
  }
  return value;
}

function fill(src: string, values: Record<string, string>): string {
  return src.replace(PLACEHOLDER_RE, (_whole, raw: string) => {
    if (raw === 'NAME') return (values['name'] ?? '').toUpperCase();
    return values[raw] ?? '';
  });
}

/** Render a template with vars. Throws TemplateError on unknown template, wrong app or bad vars. */
export function render(templateId: string, vars: Vars = {}, app?: AppKey): Rendered {
  const template = findTemplate(templateId);
  if (!template) throw new TemplateError(`unknown template "${templateId}"`, 'UNKNOWN_TEMPLATE');
  if (app !== undefined && app !== template.app) {
    throw new TemplateError(`template "${templateId}" belongs to app "${template.app}", not "${app}"`, 'WRONG_APP');
  }
  const values: Record<string, string> = {};
  for (const key of placeholders(template)) {
    const value = stringVar(vars, key);
    if (value === undefined || value.trim() === '') {
      throw new TemplateError(`template "${templateId}" needs var "${key}"`, 'MISSING_VAR');
    }
    if (key === 'amount' && !AMOUNT_RE.test(value)) {
      throw new TemplateError(`var "amount" must look like "12.50" or "1,234.50", got "${value}"`, 'INVALID_VAR');
    }
    if (key === 'last4' && !/^\d{4}$/.test(value)) {
      throw new TemplateError(`var "last4" must be 4 digits, got "${value}"`, 'INVALID_VAR');
    }
    values[key] = value;
  }
  return { template: template.id, app: template.app, title: fill(template.title, values), text: fill(template.text, values) };
}
