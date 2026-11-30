import { describe, expect, it } from 'vitest';
import { APP_PACKAGES, isAppKey, packageFor } from '../src/apps.js';
import { findTemplate, placeholders, render, requiredVars, TEMPLATES, TemplateError } from '../src/templates.js';

// Expected texts are Appendix C with sample vars filled in.
const CASES: [id: string, vars: Record<string, string>, title: string, text: string][] = [
  ['maybank_spent_at', { amount: '12.50', merchant: 'JAYA GROCER - PUBLIKA' }, 'Maybank', 'You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details'],
  ['maybank_payment_of', { amount: '15.00', merchant: 'RESTORAN CONTOH', ref: '123456' }, 'Maybank', 'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.'],
  ['maybank_m2u_paid', { amount: '8.00', merchant: 'KEDAI RUNCIT AH SENG' }, 'Maybank', 'M2U: You have successfully paid RM8.00 to KEDAI RUNCIT AH SENG.'],
  ['maybank_transferred', { amount: '300.00', name: 'HAFIZ BIN RAHMAN' }, 'Maybank', "You've transferred RM 300.00 to HAFIZ BIN RAHMAN"],
  ['maybank_received_from', { amount: '120.00', name: 'SITI AISYAH' }, 'Maybank', 'You have received RM 120.00 from SITI AISYAH.'],
  ['maybank_atm', { amount: '100.00' }, 'Maybank', 'You have withdrawn RM 100.00 from an ATM.'],
  ['maybank_limit_info', {}, 'Maybank', 'Your new transfer limit of RM 5000.00 for Interbank Transfer will be reflected after 12 hour(s). Not you? Call Maybank now.'],
  ['tng_paid_to', { amount: '6.90', merchant: 'ZUS COFFEE' }, "Touch 'n Go eWallet", 'You have paid RM6.90 to ZUS COFFEE.'],
  ['tng_transfer_success', { amount: '30.00', name: 'ALI BIN ABU' }, "Touch 'n Go eWallet", 'Transfer Successful. RM 30.00 has been successfully transferred to ALI BIN ABU.'],
  ['tng_received_from', { amount: '25.00', name: 'MEI LING' }, "Touch 'n Go eWallet", 'RM 25.00 received from MEI LING.'],
  ['tng_transferred_to_you', { amount: '10.00', name: 'Ali Bin Abu' }, "Touch 'n Go eWallet", 'ALI BIN ABU has transferred RM 10.00 to you. Tap here to check the transaction details.'],
  ['tng_reload', { amount: '50.00' }, "Touch 'n Go eWallet", "RM50.00 has been reloaded to your Touch 'n Go eWallet balance."],
  ['tng_promo_gold', {}, "Touch 'n Go eWallet", 'Harga emas turun hari ini. Miliki emas mulai RM10 saja dengan TNG eWallet!'],
  ['grab_paid', { amount: '18.40', merchant: "GrabFood - McDonald's" }, 'Grab', "Payment of RM18.40 to GrabFood - McDonald's was successful."],
  ['grab_ride', { amount: '12.00' }, 'Grab', 'Your ride receipt: RM12.00 charged to GrabPay.'],
  ['gwallet_tap', { amount: '12.50', merchant: 'Jaya Grocer', last4: '1234' }, 'Jaya Grocer', 'RM12.50 with Visa ••1234'],
  ['generic_credited', { amount: '25.00' }, 'Generic Bank', 'RM 25.00 credited to your wallet.'],
  ['generic_ambiguous', { amount: '42.00' }, 'Generic Bank', 'Refund for payment RM 42.00 is on the way.'],
];

describe('Appendix C templates (TR-SIM-04)', () => {
  it('has all 18 templates with unique ids', () => {
    expect(TEMPLATES).toHaveLength(18);
    expect(new Set(TEMPLATES.map((t) => t.id)).size).toBe(18);
    expect(CASES.map((c) => c[0]).sort()).toEqual(TEMPLATES.map((t) => t.id).sort());
  });

  it.each(CASES)('renders %s', (id, vars, title, text) => {
    const r = render(id, vars);
    expect(r.title).toBe(title);
    expect(r.text).toBe(text);
    expect(r.template).toBe(id);
  });

  it('renders exactly the TC-CAP-01..05 sample texts', () => {
    expect(render('maybank_payment_of', { amount: '15.00', merchant: 'RESTORAN CONTOH' }).text).toBe(
      'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.',
    );
    expect(render('tng_transferred_to_you', { amount: '10.00', name: 'ALI BIN ABU' }).text).toBe(
      'ALI BIN ABU has transferred RM 10.00 to you. Tap here to check the transaction details.',
    );
    expect(render('generic_credited', { amount: '25.00' }).text).toBe('RM 25.00 credited to your wallet.');
  });

  it('TR-SIM-02 Google Wallet puts the merchant in the title and amount+card in the text', () => {
    const r = render('gwallet_tap', { amount: '12.50', merchant: 'Jaya Grocer' });
    expect(r).toMatchObject({ app: 'gwallet', title: 'Jaya Grocer', text: 'RM12.50 with Visa ••1234' });
  });

  it('accepts thousands separators in amount', () => {
    expect(render('maybank_spent_at', { amount: '1,234.50', merchant: 'IKEA' }).text).toContain('RM 1,234.50 AT IKEA');
  });

  it('reports required vars (defaults for ref and last4)', () => {
    expect(requiredVars(findTemplate('maybank_payment_of')!)).toEqual(['amount', 'merchant']);
    expect(placeholders(findTemplate('maybank_payment_of')!)).toEqual(['amount', 'merchant', 'ref']);
    expect(requiredVars(findTemplate('tng_transferred_to_you')!)).toEqual(['name', 'amount']);
    expect(requiredVars(findTemplate('tng_promo_gold')!)).toEqual([]);
  });

  it('rejects unknown template, wrong app, missing and invalid vars', () => {
    const code = (fn: () => unknown): string | undefined => {
      try {
        fn();
      } catch (e) {
        return e instanceof TemplateError ? e.code : 'OTHER';
      }
      return undefined;
    };
    expect(code(() => render('nope', {}))).toBe('UNKNOWN_TEMPLATE');
    expect(code(() => render('tng_reload', { amount: '1.00' }, 'maybank'))).toBe('WRONG_APP');
    expect(code(() => render('tng_reload', {}))).toBe('MISSING_VAR');
    expect(code(() => render('tng_paid_to', { amount: '1.00', merchant: '  ' }))).toBe('MISSING_VAR');
    expect(code(() => render('tng_reload', { amount: '12.5' }))).toBe('INVALID_VAR');
    expect(code(() => render('tng_reload', { amount: 12.5 }))).toBe('INVALID_VAR');
    expect(code(() => render('gwallet_tap', { amount: '1.00', merchant: 'X', last4: '12' }))).toBe('INVALID_VAR');
  });

  it('TR-SIM-01 maps app keys to the real package names', () => {
    expect(APP_PACKAGES).toEqual({
      maybank: 'com.maybank2u.life',
      tng: 'my.com.tngdigital.ewallet',
      grab: 'com.grabtaxi.passenger',
      gwallet: 'com.google.android.apps.walletnfcrel',
      generic: 'dev.fakebank.generic',
    });
    expect(packageFor('tng')).toBe('my.com.tngdigital.ewallet');
    expect(isAppKey('maybank')).toBe(true);
    expect(isAppKey('toString')).toBe(false);
  });
});
