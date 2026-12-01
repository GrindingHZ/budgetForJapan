import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/merchant_normalizer.dart';
import 'package:bolui/features/capture/domain/rules/payment_rules.dart';
import 'package:bolui/features/capture/domain/rules/types.dart';
import 'package:bolui/features/capture/domain/usecases/build_capture_input.dart';

const maybank = 'com.maybank2u.life';
const tng = 'my.com.tngdigital.ewallet';
const grab = 'com.grabtaxi.passenger';
const wallet = 'com.google.android.apps.walletnfcrel';
const generic = 'dev.fakebank.generic';

/// Runs the capture pipeline steps that are pure (12.3): rules, key, class, own transfer.
({Matched match, String key, CounterpartyClass cls, bool own}) read(
  String pkg,
  String text, {
  String? title,
  Set<String> myAccounts = const {},
}) {
  final m = PaymentRules.match(pkg, text, title: title);
  expect(m, isA<Matched>(), reason: text);
  final match = m as Matched;
  final input = buildCaptureInput(
    match: match,
    rawText: text,
    sourcePackage: pkg,
    postTime: 0,
    notificationKey: null,
    overrideFor: (_) => null,
    myAccountKeys: myAccounts,
    signedIn: true,
  );
  return (
    match: match,
    key: input.counterpartyKey,
    cls: input.counterpartyClass,
    own: input.ownTransfer,
  );
}

void main() {
  test('TC-CAP-01 Maybank spent at a Sdn. Bhd. shop', () {
    final r = read(
      maybank,
      'You have SPENT RM 5.00 AT Café Sdn. Bhd. View details',
    );
    expect(r.match.expense.amount, Decimal.parse('5.00'));
    expect(r.match.expense.transactionType, TransactionType.withdraw);
    // Koban keeps the inner dots and drops the sentence dot before "View".
    expect(r.match.expense.merchant, 'Café Sdn. Bhd');
    expect(r.key, 'cafe');
    expect(r.cls, CounterpartyClass.business);
    expect(r.match.format, CaptureFormat.known);
  });

  test('TC-CAP-02 Maybank QR payment, REF removed', () {
    final r = read(
      maybank,
      'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.',
    );
    expect(r.match.expense.amount, Decimal.parse('15.00'));
    expect(r.match.expense.transactionType, TransactionType.withdraw);
    expect(r.match.expense.merchant, 'RESTORAN CONTOH');
    expect(r.cls, CounterpartyClass.business);
  });

  test('TC-CAP-03 TnG transfer to you is Received from a person', () {
    final r = read(
      tng,
      'ALI BIN ABU has transferred RM 10.00 to you. Tap here to check the transaction details.',
    );
    expect(r.match.expense.transactionType, TransactionType.receive);
    expect(r.match.expense.merchant, 'ALI BIN ABU');
    expect(r.cls, CounterpartyClass.person);
  });

  test('TC-CAP-04 TnG reload is an own transfer', () {
    final r = read(
      tng,
      'RM20.00 has been reloaded to your Touch ’n Go eWallet balance.',
    );
    expect(r.match.expense.amount, Decimal.parse('20.00'));
    expect(r.own, isTrue);
  });

  test('TC-CAP-05 generic credited is Received, format unknown', () {
    final r = read(generic, 'RM 25.00 credited to your wallet.');
    expect(r.match.expense.transactionType, TransactionType.receive);
    expect(r.match.format, CaptureFormat.unknown);
    expect(r.match.expense.directionClear, isTrue);
  });

  test(
    'TC-CAP-06 generic text with a debit and a credit word is direction unclear',
    () {
      final r = read(generic, 'Refund for payment RM 9.90 is on the way.');
      expect(r.match.expense.directionClear, isFalse);
    },
  );

  test(
    'TC-CAP-07 a TnG promotion with an amount still makes a card (format unknown)',
    () {
      final r = read(
        tng,
        'Harga emas turun hari ini. Miliki emas mulai RM10 saja dengan TNG eWallet!',
      );
      expect(r.match.format, CaptureFormat.unknown);
      expect(r.match.expense.amount, Decimal.parse('10.00'));
    },
  );

  test('TC-CAP-08 a text with no RM or MYR amount is no match', () {
    expect(
      PaymentRules.match(maybank, 'Your statement is ready.'),
      const NoMatch(),
    );
    expect(
      PaymentRules.match(generic, 'You paid 12.00 at Kedai'),
      const NoMatch(),
    );
  });

  test(
    'TC-CAP-12 Google Wallet: shop from the title, amount from the body',
    () {
      final r = read(wallet, 'RM 12.50 with Visa ••1234', title: 'Jaya Grocer');
      expect(r.match.expense.amount, Decimal.parse('12.50'));
      expect(r.match.expense.transactionType, TransactionType.withdraw);
      expect(r.match.expense.merchant, 'Jaya Grocer');
      expect(r.match.format, CaptureFormat.known);
      expect(r.cls, CounterpartyClass.business);
      expect(r.key, 'jaya grocer');
    },
  );

  test(
    'Google Wallet with no title falls back to the generic rule (Koban)',
    () {
      final m =
          PaymentRules.match(wallet, 'RM 12.50 with Visa ••1234') as Matched;
      expect(m.format, CaptureFormat.unknown);
      expect(m.expense.directionClear, isFalse);
    },
  );

  test('TC-CAP-13 Grab samples parse as their fixture JSON', () {
    final dir = Directory('test/fixtures/grab');
    final texts = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.txt'))
        .toList();
    expect(texts.length, greaterThanOrEqualTo(5));
    for (final f in texts) {
      final expected =
          jsonDecode(
                File(f.path.replaceAll('.txt', '.json')).readAsStringSync(),
              )
              as Map<String, Object?>;
      final r = read(grab, f.readAsStringSync());
      final e = r.match.expense;
      expect(
        {
          'amount': e.amount.toStringAsFixed(2),
          'type': e.transactionType == TransactionType.receive
              ? 'received'
              : 'spent',
          'counterpartyName': e.merchant,
          'counterpartyKey': r.key,
          'counterpartyClass': r.cls.name,
          'captureFormat': r.match.format.name,
          'directionClear': e.directionClear,
          'categoryHint': r.match.categoryHint,
        },
        expected,
        reason: f.path,
      );
    }
  });

  test('TC-CAP-14 RM 1,234.50 and MYR1234.5 give an exact 1234.50', () {
    for (final t in ['RM 1,234.50 spent at KEDAI', 'MYR1234.5 debited']) {
      final m = PaymentRules.match(generic, t) as Matched;
      expect(m.expense.amount, Decimal.parse('1234.50'));
      expect(m.expense.amount.toStringAsFixed(2), '1234.50');
    }
  });

  test(
    'TC-CAP-15 the card tail "with your Maybank Debit Card ending 3729" is removed',
    () {
      expect(
        MerchantNormalizer.clean(
          'KEDAI RUNCIT AMAN with your Maybank Debit Card ending 3729',
        ),
        'KEDAI RUNCIT AMAN',
      );
      final r = read(
        maybank,
        "You've just spent RM 23.40 at KEDAI RUNCIT AMAN with your Maybank Debit Card ending 3729.",
      );
      expect(r.match.expense.merchant, 'KEDAI RUNCIT AMAN');
    },
  );

  test('a business key is queued for a lookup only when signed in (12.3)', () {
    final m =
        PaymentRules.match(
              maybank,
              'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.',
            )
            as Matched;
    bool queued(bool signedIn) => buildCaptureInput(
      match: m,
      rawText: '',
      sourcePackage: maybank,
      postTime: 0,
      notificationKey: null,
      overrideFor: (_) => null,
      myAccountKeys: const {},
      signedIn: signedIn,
    ).enqueueLookup;
    expect(queued(true), isTrue);
    expect(queued(false), isFalse);
    final person =
        PaymentRules.match(tng, 'ALI BIN ABU has transferred RM 10.00 to you.')
            as Matched;
    expect(
      buildCaptureInput(
        match: person,
        rawText: '',
        sourcePackage: tng,
        postTime: 0,
        notificationKey: null,
        overrideFor: (_) => null,
        myAccountKeys: const {},
        signedIn: true,
      ).enqueueLookup,
      isFalse,
      reason: 'BR-KEY-03: persons never leave the phone',
    );
  });
}
