import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/categories/domain/entities/category.dart';
import '../platform/listener_control.dart';
import '../utils/app_names.dart';
import '../utils/periods.dart';
import 'providers.dart';
import 'repositories.dart';
import 'session.dart' show appResumesProvider;

export 'session.dart' show accountDataGenerationProvider, sessionUserIdProvider;

/// Shared read state that several screens show.

/// Every category that is not deleted, in display order.
final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

/// Categories by id. Empty while loading.
final categoryMapProvider = Provider<Map<String, Category>>((ref) {
  final list = ref.watch(categoriesProvider).value ?? const <Category>[];
  return {for (final c in list) c.id: c};
});

/// Home's search pill asks Activity to focus its search field: true until
/// the field has taken focus.
class SearchFocusRequest extends Notifier<bool> {
  @override
  bool build() => false;

  void request() => state = true;

  void done() => state = false;
}

final activitySearchFocusProvider = NotifierProvider<SearchFocusRequest, bool>(
  SearchFocusRequest.new,
);

/// The number of waiting cards without the held ones (Home, BR-CHK-07).
final waitingCountProvider = StreamProvider<int>(
  (ref) => ref.watch(paymentChecksProvider).watchVisibleCount(),
);

/// Tracking status for the Home pill and Troubleshooting (BR-BG-04).
class TrackingStatus {
  const TrackingStatus({required this.accessGranted, required this.connected});

  final bool accessGranted;
  final bool connected;

  bool get isTracking => accessGranted && connected;
}

/// Read again on every app resume (back from the notification-access
/// settings, also while onboarding shows instead of the shell) and with
/// `ref.invalidate(trackingStatusProvider)`.
final trackingStatusProvider = FutureProvider<TrackingStatus>((ref) async {
  final resumes = ref.watch(appResumesProvider);
  if (resumes != null) {
    final sub = resumes().listen((_) => ref.invalidateSelf());
    ref.onDispose(sub.cancel);
  }
  final ListenerControl listener = ref.watch(listenerControlProvider);
  final granted = await listener.isAccessGranted();
  final connected = granted && await listener.isConnected();
  return TrackingStatus(accessGranted: granted, connected: connected);
});

/// App names by package (Android labels, with the known names as fallback).
final appLabelsProvider = FutureProvider.family<String, String>((
  ref,
  packageName,
) async {
  try {
    final labels = await ref.watch(deviceControlProvider).appLabels([
      packageName,
    ]);
    return appNameOf(packageName, labels);
  } catch (_) {
    return appNameOf(packageName);
  }
});

/// The current MYT month. Screens that show "this month" watch it, so a
/// resume after a month boundary moves them on ([CalendarMonth.refresh]).
class CalendarMonth extends Notifier<YearMonth> {
  @override
  YearMonth build() => YearMonth.ofInstant(ref.watch(clockProvider).now());

  void refresh() {
    final now = YearMonth.ofInstant(ref.read(clockProvider).now());
    if (now != state) state = now;
  }
}

final calendarMonthProvider = NotifierProvider<CalendarMonth, YearMonth>(
  CalendarMonth.new,
);

/// The MYT months holding at least one saved payment, newest first, with the
/// current month always in. The month pickers offer only these.
final monthsWithPaymentsProvider = StreamProvider<List<YearMonth>>((ref) {
  final current = ref.watch(calendarMonthProvider);
  return ref.watch(paymentRepositoryProvider).watchAll().map((payments) {
    final months = {current};
    for (final p in payments) {
      if (p.isDeleted) continue;
      months.add(
        YearMonth.ofInstant(
          DateTime.fromMillisecondsSinceEpoch(p.paidAt, isUtc: true),
        ),
      );
    }
    return months.toList()..sort((a, b) => b.compareTo(a));
  });
});
