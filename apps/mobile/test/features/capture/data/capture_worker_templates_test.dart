import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/platform/capture_host.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/mappers/waiting_payment_mapper.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/template_store_impl.dart';
import 'package:bolui/features/capture/data/services/capture_worker.dart';
import 'package:bolui/features/capture/data/services/own_names.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/entities/capture_template.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/skeleton.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../support/fake_capture_host.dart';
import '../../../support/test_db.dart';
import 'capture_worker_test.dart' show SpyAiScheduler;

const tng = 'my.com.tngdigital.ewallet';
const maybank = 'com.maybank2u.life';
const T = 1762000000000;

// Texts of packages/api-contract/fixtures/skeleton-vectors.json.
const paidTitle = 'Payment';
const paidText = 'You have paid RM4.23 for KOPI KITA (M) SDN BHD.';
const promoTitle = 'Weekend treat!';
const promoText = 'Get up to RM50 cashback with GOpayLater. T&C apply.';
const receivedTitle = 'Ka-ching! Incoming Money.';
const receivedText = 'RM 0.10 received from TANING MARIO for ZEIN HENSON.';
const qrText =
    'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.';

/// A template learned from a labelled example, as the server makes one.
CaptureTemplate learned(
  String id,
  String app,
  String? title,
  String text, {
  String? counterparty,
  int? amountSen,
  bool isPayment = true,
  PaymentType? type = PaymentType.spent,
  AiCounterpartyKind kind = AiCounterpartyKind.business,
  String? categoryId = 'food',
}) => CaptureTemplate(
  id: id,
  app: app,
  title: skeletonOf(title, counterparty),
  body: skeletonOf(text, counterparty),
  isPayment: isPayment,
  type: isPayment ? type : null,
  counterpartyKind: kind,
  categoryId: isPayment ? categoryId : null,
  amountIndex: amountSen == null ? null : amountIndexOf(title, text, amountSen),
);

QueuedNotification row(
  int id,
  String pkg,
  String text, {
  String? title,
  String? channel,
}) => QueuedNotification(
  id: id,
  logId: 'log-$id',
  packageName: pkg,
  title: title,
  text: text,
  postTime: T - 60000 * id,
  notificationKey: 'k$id',
  channel: channel,
);

void main() {
  late AppDatabase db;
  late FakeCaptureHost host;
  late SharedPreferencesAsync prefs;
  late CaptureWorker worker;
  late DriftTemplateStore templates;
  late SpyAiScheduler aiReading;
  late CounterpartyOverrideRepositoryImpl overrides;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    await prefs.setStringList('payment_app_allowlist', [tng, maybank]);
    await prefs.setBool(SessionFlags.signedInKey, true);
    db = memoryDb();
    host = FakeCaptureHost();
    final clock = FixedClock(
      DateTime.fromMillisecondsSinceEpoch(T, isUtc: true),
    );
    final outbox = OutboxWriter(db, clock);
    final myAccounts = MyAccountsRepositoryImpl(
      db,
      outbox,
      clock: clock,
      ids: SequentialIdGenerator('acc-'),
    );
    overrides = CounterpartyOverrideRepositoryImpl(db, outbox, clock: clock);
    templates = DriftTemplateStore(db, clock: clock);
    worker = CaptureWorker(
      host: host,
      payments: PendingPaymentRepositoryImpl(
        db,
        clock: clock,
        ids: SequentialIdGenerator('card-'),
      ),
      paymentApps: PaymentApps(prefs, host),
      myAccounts: myAccounts,
      overrides: overrides,
      isSignedIn: () => SessionFlags.isSignedIn(prefs),
      aiReading: aiReading = SpyAiScheduler(),
      templates: templates,
      names: MyAccountsAndProfileNames(
        myAccounts: myAccounts,
        profileName: () async => 'Zein Henson',
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> trust(List<CaptureTemplate> list) =>
      templates.apply(TemplateUpdate(trusted: list));

  Future<List<PendingPaymentRow>> cards() =>
      db.select(db.pendingPayments).get();

  test(
    'a payment template makes a known card with its reading, not sent',
    () async {
      await trust([
        learned(
          't-paid',
          tng,
          paidTitle,
          paidText,
          counterparty: 'KOPI KITA (M) SDN BHD',
          amountSen: 423,
        ),
      ]);
      host.queue.add(
        row(
          1,
          tng,
          'You have paid RM12.00 for ZUS COFFEE SDN BHD.',
          title: paidTitle,
          channel: 'pay',
        ),
      );
      await worker.drain();
      expect(host.finished, [(1, 'WAITING', 'ZUS COFFEE SDN BHD · RM 12.00')]);
      final c = (await cards()).single;
      final w = waitingFromRow(c);
      expect(w.format.name, 'known');
      expect(w.amount.toString(), '12');
      expect(w.merchant, 'ZUS COFFEE SDN BHD');
      expect(w.type, PaymentType.spent);
      expect(w.counterpartyClass, CounterpartyClass.business);
      expect((c.aiStatus, c.templateId, c.channel), ('done', 't-paid', 'pay'));
      expect(w.ai?.confidence, 0.9);
      // The wording is every shop's: the template gives no category (the
      // shop's own suggestions do).
      expect(w.ai?.categoryId, isNull);
      expect(w.templateId, 't-paid');
      expect(aiReading.calls, 0);
    },
  );

  test('the holder\'s name is [ME] before a template reads the text', () async {
    await trust([
      learned(
        't-recv',
        tng,
        receivedTitle,
        'RM 0.10 received from TANING MARIO for [ME].',
        counterparty: 'TANING MARIO',
        amountSen: 10,
        type: PaymentType.received,
        kind: AiCounterpartyKind.person,
        categoryId: 'income',
      ),
    ]);
    host.queue.add(row(1, tng, receivedText, title: receivedTitle));
    await worker.drain();
    final w = waitingFromRow((await cards()).single);
    expect(w.templateId, 't-recv');
    expect(w.type, PaymentType.received);
    expect(w.merchant, 'TANING MARIO');
    expect(w.counterpartyClass, CounterpartyClass.person);
    // A received wording keeps the template's category.
    expect(w.ai?.categoryId, 'income');
  });

  test('a user\'s shop/person setting still wins over the template', () async {
    await overrides.set('zus coffee', CounterpartyClass.person);
    await trust([
      learned(
        't-paid',
        tng,
        paidTitle,
        paidText,
        counterparty: 'KOPI KITA (M) SDN BHD',
        amountSen: 423,
      ),
    ]);
    host.queue.add(
      row(1, tng, 'You have paid RM12.00 for ZUS COFFEE.', title: paidTitle),
    );
    await worker.drain();
    expect(
      waitingFromRow((await cards()).single).counterpartyClass,
      CounterpartyClass.person,
    );
  });

  test('a template card goes through the duplicate checks', () async {
    await trust([
      learned(
        't-paid',
        tng,
        paidTitle,
        paidText,
        counterparty: 'KOPI KITA (M) SDN BHD',
        amountSen: 423,
      ),
    ]);
    host.queue.add(row(1, tng, paidText, title: paidTitle));
    await worker.drain();
    host.queue.add(
      QueuedNotification(
        id: 2,
        logId: 'log-2',
        packageName: tng,
        title: paidTitle,
        text: paidText,
        postTime: T - 60000,
        notificationKey: 'k1',
      ),
    );
    await worker.drain();
    expect(host.finished.last, (
      2,
      'SKIPPED_DUPLICATE',
      'Duplicate within dedup window',
    ));
    expect(await cards(), hasLength(1));
  });

  test('a non-payment template skips it as not a payment', () async {
    await trust([
      learned('t-promo', tng, promoTitle, promoText, isPayment: false),
    ]);
    host.queue.add(row(1, tng, promoText, title: promoTitle));
    await worker.drain();
    expect(host.finished, [
      (1, 'SKIPPED_NOT_PAYMENT', 'Known non-payment wording'),
    ]);
    expect(await cards(), isEmpty);
  });

  test('a template reads before the strict rules', () async {
    await trust([learned('t-qr', maybank, null, qrText, isPayment: false)]);
    host.queue.add(row(1, maybank, qrText));
    await worker.drain();
    expect(host.finished.single.$2, 'SKIPPED_NOT_PAYMENT');
  });

  test(
    'a payment template with no amount falls through to the rules',
    () async {
      await trust([
        learned('t-paid', tng, paidTitle, paidText, counterparty: 'KOPI KITA'),
      ]);
      host.queue.add(row(1, tng, paidText, title: paidTitle));
      await worker.drain();
      final c = (await cards()).single;
      expect(
        (c.format, c.aiStatus, c.templateId),
        ('unknown', 'pending', null),
      );
    },
  );

  test('a template of another app is not used', () async {
    await trust([
      learned('t-promo', maybank, promoTitle, promoText, isPayment: false),
    ]);
    host.queue.add(row(1, tng, promoText, title: promoTitle));
    await worker.drain();
    expect(host.finished.single.$2, 'WAITING');
  });

  group('promotion channel', () {
    setUp(
      () => templates.apply(
        const TemplateUpdate(promoChannels: {(app: tng, channel: 'promo')}),
      ),
    );

    test('a catch-all text on a promotion channel is skipped', () async {
      host.queue.add(
        row(1, tng, promoText, title: promoTitle, channel: 'promo'),
      );
      await worker.drain();
      expect(host.finished, [(1, 'SKIPPED_NOT_PAYMENT', 'Promotion channel')]);
      expect(await cards(), isEmpty);
    });

    test('a strict rule wins over the promotion channel', () async {
      host.queue.add(
        row(1, tng, 'You have paid RM 8.00 to KEDAI RUNCIT.', channel: 'promo'),
      );
      await worker.drain();
      final c = (await cards()).single;
      expect((c.format, c.channel), ('known', 'promo'));
    });

    test('another channel reaches the catch-all, format unknown', () async {
      host.queue.add(row(1, tng, promoText, title: promoTitle, channel: 'pay'));
      await worker.drain();
      final c = (await cards()).single;
      expect((c.format, c.aiStatus, c.channel), ('unknown', 'pending', 'pay'));
      expect(aiReading.calls, 1);
    });
  });

  test('no template and no amount: skipped as before', () async {
    host.queue.add(row(1, tng, 'Your statement is ready.'));
    await worker.drain();
    expect(host.finished.single.$2, 'SKIPPED_NO_RULE');
  });
}
