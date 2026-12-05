import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/drift_unit_of_work.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/template_store_impl.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/entities/capture_input.dart';
import 'package:bolui/features/capture/domain/entities/waiting_payment.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/parsed_expense.dart';
import 'package:bolui/features/capture/domain/rules/types.dart';
import 'package:bolui/features/check_payments/domain/check_rules.dart';
import 'package:bolui/features/check_payments/domain/payment_checks.dart';
import 'package:bolui/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

import '../../../support/test_db.dart';

const tng = 'my.com.tngdigital.ewallet';
const promoText = 'Get up to RM50 cashback with GOpayLater. T&C apply.';
const paidText = 'You have paid RM4.23 for KOPI KITA (M) SDN BHD.';
final T = DateTime.utc(2026, 12, 5, 4).millisecondsSinceEpoch;
const hold = Duration(minutes: 10);

WaitingPayment waiting({
  CaptureFormat format = CaptureFormat.unknown,
  AiReadStatus aiStatus = AiReadStatus.pending,
  int createdAt = 0,
}) => WaitingPayment(
  id: 'w',
  amount: Decimal.fromInt(50),
  type: PaymentType.spent,
  sourcePackage: tng,
  rawNotificationText: promoText,
  postTime: 0,
  dedupKey: 'd',
  format: format,
  createdAt: createdAt,
  aiStatus: aiStatus,
);

void main() {
  group('ADR 0025 rules', () {
    test('an unknown-format card is held while pending, 10 minutes', () {
      final p = waiting();
      expect(heldForAi(p, nowMs: 0), isTrue);
      expect(heldForAi(p, nowMs: hold.inMilliseconds - 1), isTrue);
      expect(heldForAi(p, nowMs: hold.inMilliseconds), isFalse);
    });

    test('a known card, a done, failed or skipped reading is not held', () {
      expect(
        heldForAi(waiting(format: CaptureFormat.known), nowMs: 0),
        isFalse,
      );
      for (final s in [
        AiReadStatus.done,
        AiReadStatus.failed,
        AiReadStatus.skipped,
      ]) {
        expect(
          heldForAi(waiting(aiStatus: s), nowMs: 0),
          isFalse,
          reason: '$s',
        );
      }
    });

    test('"Unchecked": format unknown and no reading done', () {
      expect(isUnchecked(waiting()), isTrue);
      expect(isUnchecked(waiting(aiStatus: AiReadStatus.skipped)), isTrue);
      expect(isUnchecked(waiting(aiStatus: AiReadStatus.failed)), isTrue);
      expect(isUnchecked(waiting(aiStatus: AiReadStatus.done)), isFalse);
      expect(isUnchecked(waiting(format: CaptureFormat.known)), isFalse);
    });
  });

  group('PaymentChecks', () {
    late AppDatabase db;
    late FixedClock clock;
    late PendingPaymentRepositoryImpl pending;
    late DriftTemplateStore templates;
    late PaymentChecks checks;

    setUp(() {
      db = memoryDb();
      clock = FixedClock(DateTime.fromMillisecondsSinceEpoch(T, isUtc: true));
      pending = PendingPaymentRepositoryImpl(
        db,
        clock: clock,
        ids: SequentialIdGenerator('card-'),
      );
      templates = DriftTemplateStore(db, clock: clock);
      checks = PaymentChecks(
        pending: pending,
        payments: PaymentRepositoryImpl(
          db,
          OutboxWriter(db, clock),
          clock: clock,
          ids: SequentialIdGenerator('pay-'),
        ),
        unitOfWork: DriftUnitOfWork(db),
        hold: const Duration(minutes: 1),
        clock: clock,
        templates: templates,
      );
    });
    tearDown(() async {
      await checks.dispose();
      await db.close();
    });

    Future<String> card({
      required String key,
      required String text,
      CaptureFormat format = CaptureFormat.known,
      bool sendToAi = false,
      AiReading? ai,
      String amount = '4.23',
    }) async => (await pending.capture(
      CaptureInput(
        parsed: ParsedExpense(
          amount: Decimal.parse(amount),
          currency: 'MYR',
          merchant: format == CaptureFormat.known ? 'KOPI KITA' : null,
          confidence: ParseConfidence.high,
        ),
        format: format,
        rawText: text,
        sourcePackage: tng,
        postTime: T - 60000,
        notificationKey: key,
        counterpartyKey: format == CaptureFormat.known ? 'kopi kita' : '',
        counterpartyClass: CounterpartyClass.business,
        ownTransfer: false,
        sendToAi: sendToAi,
        ai: ai,
      ),
    ))!;

    Future<List<String>> visible() async => [
      for (final p in await checks.watchVisible().first) p.id,
    ];

    test(
      'a card waiting for its AI reading is hidden from the list and the count',
      () async {
        final held = await card(
          key: 'k1',
          text: promoText,
          format: CaptureFormat.unknown,
          sendToAi: true,
        );
        final signedOut = await card(
          key: 'k2',
          text: 'Get up to RM60 cashback with GOpayLater. T&C apply.',
          format: CaptureFormat.unknown,
          amount: '60.00',
        );
        expect(await visible(), [signedOut]);
        expect(await checks.visibleCount(), 1);
        clock.advance(hold);
        expect(await visible(), unorderedEquals([signedOut, held]));
        expect(await checks.visibleCount(), 2);
      },
    );

    test('the held card shows when its hold ends, with no new rows', () async {
      final held = await card(
        key: 'k1',
        text: promoText,
        format: CaptureFormat.unknown,
        sendToAi: true,
      );
      clock.advance(hold - const Duration(milliseconds: 100));
      final seen = <List<String>>[];
      final sub = checks.watchVisible().listen(
        (l) => seen.add([for (final p in l) p.id]),
      );
      addTearDown(sub.cancel);
      await pumpEventQueue();
      expect(seen.last, isEmpty);
      clock.advance(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(seen.last, [held]);
    });

    const reading = AiReading(
      isPayment: true,
      type: PaymentType.spent,
      amountSen: 423,
      counterparty: 'KOPI KITA',
      counterpartyKind: AiCounterpartyKind.business,
      categoryId: 'food',
      confidence: 0.9,
      templateId: 'tpl-1',
    );

    Future<Map<String, bool>> votes() async => {
      for (final v in await templates.feedback(limit: 50))
        v.templateId: v.isPayment,
    };

    test('saving a template card votes payment', () async {
      final id = await card(key: 'k1', text: paidText, ai: reading);
      checks.hold(id, save: true, categoryId: 'food');
      checks.flushHold();
      await checks.idle;
      expect(await votes(), {'tpl-1': true});
    });

    test('"Not a payment" on a template card votes not', () async {
      final id = await card(key: 'k1', text: paidText, ai: reading);
      checks.hold(id, save: false);
      checks.flushHold();
      await checks.idle;
      expect(await votes(), {'tpl-1': false});
    });

    test('a card without a template votes nothing', () async {
      final id = await card(key: 'k1', text: paidText);
      checks.hold(id, save: true);
      checks.flushHold();
      await checks.idle;
      expect(await votes(), isEmpty);
    });
  });
}
