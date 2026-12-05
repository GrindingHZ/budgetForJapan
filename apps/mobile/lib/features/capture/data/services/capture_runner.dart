import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/outbox_writer.dart';
import '../../../../core/platform/capture_host.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/ids.dart';
import '../repositories/my_accounts_repository_impl.dart';
import '../repositories/pending_payment_repository_impl.dart';
import '../repositories/template_store_impl.dart';
import '../../domain/repositories/ai_reading_repositories.dart';
import 'ai_reading_work.dart';
import 'capture_worker.dart';
import 'own_names.dart';
import 'payment_apps.dart';

/// Starts capture in the background engine (Koban runCapture).
///
/// The drain handler is set first, so a native `drain` call always has a
/// listener. When [open] fails, this function throws, and the next `drain`
/// call tries to open again and then reads the queue. After the open, the
/// worker reads the rows that the queue got before Dart was ready.
/// [profileName] is the signed-in name, masked before template matching.
Future<CaptureWorker> runCapture({
  required CaptureHost host,
  required Future<AppDatabase> Function() open,
  required SharedPreferencesAsync prefs,
  Clock clock = const SystemClock(),
  IdGenerator ids = const UuidV7Generator(),
  AiReadingScheduler? aiReading,
  Future<String?> Function()? profileName,
}) async {
  Future<CaptureWorker>? starting;

  Future<CaptureWorker> start() async {
    final db = await open();
    final outbox = OutboxWriter(db, clock);
    final overrides = CounterpartyOverrideRepositoryImpl(
      db,
      outbox,
      clock: clock,
    );
    final myAccounts = MyAccountsRepositoryImpl(
      db,
      outbox,
      clock: clock,
      ids: ids,
    );
    return CaptureWorker(
      host: host,
      payments: PendingPaymentRepositoryImpl(
        db,
        clock: clock,
        ids: ids,
        overrides: overrides,
      ),
      paymentApps: PaymentApps(prefs, host),
      myAccounts: myAccounts,
      overrides: overrides,
      isSignedIn: () => SessionFlags.isSignedIn(prefs),
      aiReading:
          aiReading ?? WorkmanagerAiReadingScheduler(sdkInt: host.sdkInt),
      templates: DriftTemplateStore(db, clock: clock),
      names: MyAccountsAndProfileNames(
        myAccounts: myAccounts,
        profileName: profileName ?? () async => null,
      ),
    );
  }

  // A failed start is not kept, so the next call tries again.
  Future<CaptureWorker> ready() =>
      starting ??= start().catchError((Object e, StackTrace s) {
        starting = null;
        Error.throwWithStackTrace(e, s);
      });

  host.onDrain(() async => (await ready()).drain());
  final worker = await ready();
  await worker.drain();
  return worker;
}
