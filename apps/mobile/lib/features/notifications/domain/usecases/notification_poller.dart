import '../repositories/notifications_repository.dart';
import '../rules/notification_routing.dart';

/// Fetches the notifications that are new since the saved cursor and shows
/// each on the phone. Runs after every successful sync.
class NotificationPoller {
  NotificationPoller({
    required NotificationsRepository repository,
    required LocalNotifier notifier,
    required Future<String?> Function() userId,
    this.pageSize = 50,
    this.maxPages = 20,
  }) : _repository = repository,
       _notifier = notifier,
       _userId = userId;

  final NotificationsRepository _repository;
  final LocalNotifier _notifier;

  /// The signed-in user with consent, or null.
  final Future<String?> Function() _userId;
  final int pageSize;
  final int maxPages;

  Future<int>? _running;

  /// The number of notifications shown. Never throws.
  Future<int> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<int> _run() async {
    var shown = 0;
    try {
      final user = await _userId();
      if (user == null) return 0;
      var cursor = await _repository.cursor(user);
      final seen = await _repository.shownIds();
      for (var i = 0; i < maxPages; i++) {
        final page = await _repository.fetch(after: cursor, limit: pageSize);
        for (final n in page.items) {
          if (!seen.add(n.id)) continue;
          await _notifier.show(n, location: notificationLocation(n));
          await _repository.markShown(n.id);
          shown++;
        }
        // Null only for an empty page: keep the saved one, or the next run
        // replays the last 24 hours.
        final next = page.nextCursor;
        if (page.items.isEmpty || next == null) break;
        // Saved only after the page is shown, so a crash shows it again
        // rather than never.
        await _repository.saveCursor(user, next);
        cursor = next;
        if (page.items.length < pageSize) break;
      }
    } catch (_) {
      // Offline or signed out meanwhile: the next sync tries again.
    }
    return shown;
  }
}
