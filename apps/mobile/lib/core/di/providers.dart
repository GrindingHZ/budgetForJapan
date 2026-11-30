import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../database/drift_unit_of_work.dart';
import '../database/external_writes.dart';
import '../database/outbox_writer.dart';
import '../platform/capture_host.dart';
import '../platform/device_control.dart';
import '../platform/listener_control.dart';
import '../utils/clock.dart';
import '../utils/ids.dart';
import '../utils/unit_of_work.dart';

/// Root providers (spec 12.2 core/di). Providers are the only DI mechanism.
///
/// [databaseProvider] has no default: `main()` opens the database and overrides
/// it (`databaseProvider.overrideWithValue(db)`); tests pass an in-memory one.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

/// TR-ARC-05: time.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// TR-ARC-05: ids (UUID v7).
final idGeneratorProvider = Provider<IdGenerator>(
  (ref) => const UuidV7Generator(),
);

/// Settings (shared_preferences async API).
final prefsProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

/// TR-SYN-01: every repository of a synced entity writes through this.
final outboxWriterProvider = Provider<OutboxWriter>(
  (ref) => OutboxWriter(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

/// One drift transaction over several repository calls.
final unitOfWorkProvider = Provider<UnitOfWork>(
  (ref) => DriftUnitOfWork(ref.watch(databaseProvider)),
);

/// Polls for writes of the capture isolate while the app is in front.
final externalWritesProvider = Provider<ExternalWrites>((ref) {
  final w = ExternalWrites(ref.watch(databaseProvider));
  ref.onDispose(w.stop);
  return w;
});

/// Platform channels (my.bolui.app/capture | listener | device).
final captureHostProvider = Provider<CaptureHost>(
  (ref) => ChannelCaptureHost(),
);
final listenerControlProvider = Provider<ListenerControl>(
  (ref) => ListenerControl(),
);
final deviceControlProvider = Provider<DeviceControl>((ref) => DeviceControl());
