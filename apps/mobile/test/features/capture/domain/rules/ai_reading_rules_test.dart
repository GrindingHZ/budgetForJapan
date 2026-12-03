import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/entities/waiting_payment.dart';
import 'package:bolui/features/capture/domain/rules/ai_reading_rules.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/types.dart';
import 'package:bolui/features/check_payments/domain/check_rules.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

WaitingPayment card({
  String amount = '0.10',
  String? merchant = 'TANING MARIO',
  PaymentType type = PaymentType.received,
  bool edited = false,
  bool unclear = false,
  String key = 'taning mario',
  CounterpartyClass cls = CounterpartyClass.unknown,
  bool ownTransfer = false,
  AiReading? ai,
}) => WaitingPayment(
  id: 'w1',
  amount: Decimal.parse(amount),
  merchant: merchant,
  type: type,
  sourcePackage: 'my.com.tngdigital.ewallet',
  rawNotificationText: 'RM 0.10 received from TANING MARIO for ZEIN HENSON',
  postTime: 1,
  dedupKey: 'd1',
  format: CaptureFormat.known,
  createdAt: 1,
  edited: edited,
  directionUnclear: unclear,
  counterpartyKey: key,
  counterpartyClass: cls,
  ownTransfer: ownTransfer,
  aiStatus: AiReadStatus.pending,
  ai: ai,
);

const tngPerson = AiReading(
  isPayment: true,
  type: PaymentType.received,
  amountSen: 10,
  currency: 'MYR',
  counterparty: 'TANING MARIO',
  counterpartyKind: AiCounterpartyKind.person,
  categoryId: 'income',
  confidence: 0.92,
);

WaitingPayment merge(
  WaitingPayment c,
  AiReading ai, {
  Map<String, CounterpartyClass> overrides = const {},
  Set<String> mine = const {},
}) => AiReadingRules.merge(
  c,
  ai,
  overrideFor: (k) => overrides[k],
  myAccountKeys: mine,
);

void main() {
  group('merge (BR-AIX-05)', () {
    test('a sure reading: kind from the AI, status done, reading kept', () {
      final m = merge(card(), tngPerson);
      expect(m.aiStatus, AiReadStatus.done);
      expect(m.ai, tngPerson);
      expect(m.counterpartyClass, CounterpartyClass.person);
      expect(m.type, PaymentType.received);
      expect(m.amount, Decimal.parse('0.10'));
      expect(m.dedupKey, 'd1');
    });

    test('type and name: the AI wins at 0.5 and up, not below', () {
      const ai = AiReading(
        isPayment: true,
        type: PaymentType.spent,
        counterparty: 'ZUS Coffee',
        counterpartyKind: AiCounterpartyKind.business,
        confidence: 0.5,
      );
      final m = merge(card(merchant: 'ZUS', key: 'zus', unclear: true), ai);
      expect(
        (m.type, m.directionUnclear, m.merchant, m.counterpartyKey),
        (PaymentType.spent, false, 'ZUS Coffee', 'zus coffee'),
      );
      expect(m.counterpartyClass, CounterpartyClass.business);

      final low = merge(
        card(merchant: 'ZUS', key: 'zus', unclear: true),
        const AiReading(
          isPayment: true,
          type: PaymentType.spent,
          counterparty: 'ZUS Coffee',
          counterpartyKind: AiCounterpartyKind.business,
          confidence: 0.49,
        ),
      );
      expect(
        (low.type, low.directionUnclear, low.merchant, low.counterpartyClass),
        (PaymentType.received, true, 'ZUS', CounterpartyClass.unknown),
      );
      expect(low.aiStatus, AiReadStatus.done);
    });

    test('the amount: the regex amount stays; 0 takes the AI amount', () {
      const other = AiReading(
        isPayment: true,
        type: PaymentType.received,
        amountSen: 1000,
        confidence: 0.9,
      );
      expect(merge(card(), other).amount, Decimal.parse('0.10'));
      expect(merge(card(amount: '0'), other).amount, Decimal.parse('10.00'));
    });

    test('own_account makes an own transfer; so does a My accounts name', () {
      const own = AiReading(
        isPayment: true,
        type: PaymentType.spent,
        amountSen: 10000,
        counterpartyKind: AiCounterpartyKind.ownAccount,
        confidence: 0.9,
      );
      final m = merge(card(merchant: null, key: ''), own);
      expect(m.ownTransfer, isTrue);
      expect(m.merchant, isNull);

      final mine = merge(
        card(merchant: 'X', key: 'x'),
        const AiReading(
          isPayment: true,
          counterparty: 'ZEIN HENSON',
          counterpartyKind: AiCounterpartyKind.person,
          confidence: 0.9,
        ),
        mine: {'zein henson'},
      );
      expect(mine.ownTransfer, isTrue);
    });

    test('a name with [ME] is never taken as the counterparty', () {
      final m = merge(
        card(),
        const AiReading(
          isPayment: true,
          counterparty: '[ME]',
          counterpartyKind: AiCounterpartyKind.person,
          confidence: 0.9,
        ),
      );
      expect((m.merchant, m.counterpartyKey), ('TANING MARIO', 'taning mario'));
    });

    test('the user\'s shop/person setting still wins over the AI kind', () {
      final m = merge(
        card(),
        tngPerson,
        overrides: {'taning mario': CounterpartyClass.business},
      );
      expect(m.counterpartyClass, CounterpartyClass.business);
    });

    test('an edited card keeps every field; only the reading is stored', () {
      final edited = card(edited: true, merchant: 'Mine', key: 'mine');
      final m = merge(edited, tngPerson);
      expect(
        (m.merchant, m.counterpartyClass),
        ('Mine', CounterpartyClass.unknown),
      );
      expect((m.aiStatus, m.ai), (AiReadStatus.done, tngPerson));
    });

    test('not a payment: nothing changes but the reading', () {
      final m = merge(
        card(),
        const AiReading(
          isPayment: false,
          type: PaymentType.spent,
          counterparty: 'Promo',
          confidence: 0.95,
        ),
      );
      expect((m.type, m.merchant), (PaymentType.received, 'TANING MARIO'));
    });

    test('retries wait 1, 5, 15 then 60 minutes', () {
      expect(
        [for (var i = 1; i <= 5; i++) AiReadingRules.retryDelay(i).inMinutes],
        [1, 5, 15, 60, 60],
      );
    });
  });

  group('card hints (BR-AIX-05)', () {
    test('"AI read RM X" only when the AI amount differs', () {
      expect(aiAmountHint(card(ai: tngPerson)), isNull);
      expect(
        aiAmountHint(
          card(
            ai: const AiReading(
              isPayment: true,
              amountSen: 1000,
              confidence: 0.9,
            ),
          ),
        ),
        Decimal.parse('10.00'),
      );
      expect(aiAmountHint(card()), isNull);
    });

    test('"Might not be a payment" from 0.8', () {
      AiReading notPayment(double c) =>
          AiReading(isPayment: false, confidence: c);
      expect(mightNotBePayment(card(ai: notPayment(0.8))), isTrue);
      expect(mightNotBePayment(card(ai: notPayment(0.79))), isFalse);
      expect(mightNotBePayment(card(ai: tngPerson)), isFalse);
    });

    test('the AI category reaches the engine only for the card\'s type', () {
      expect(aiGuessOf(card(ai: tngPerson))?.canonicalId, 'income');
      expect(aiGuessOf(card(type: PaymentType.spent, ai: tngPerson)), isNull);
      expect(aiGuessOf(card()), isNull);
    });
  });
}
