import '../entities/ai_reading.dart';
import '../entities/waiting_payment.dart';

/// One notification as it leaves the phone: the holder's names are already
/// replaced by [ME] (BR-AIX-02).
class ExtractItem {
  const ExtractItem({
    required this.id,
    required this.app,
    this.title,
    required this.text,
    this.postedAt,
    this.channel,
  });

  final String id;
  final String app;
  final String? title;
  final String text;
  final DateTime? postedAt;

  /// The notification channel id (ADR 0025).
  final String? channel;
}

/// POST /v1/capture/extract. Throws on any failure (offline, 503
/// AI_UNAVAILABLE, a bad body); an id missing from the answer got no reading.
abstract interface class CaptureExtractApi {
  Future<Map<String, AiReading>> extract(List<ExtractItem> items);
}

/// The AI reading columns of waiting payments.
abstract interface class AiReadingStore {
  /// True when [claimDue] would give a card at [nowMs]. Cheap: one query.
  Future<bool> hasDue({required int nowMs});

  /// Waiting payments that are due (pending, or failed with tries left and the
  /// backoff over), oldest first, at most [limit]. They are leased until
  /// [nowMs] + [leaseMs], so a second drain in another isolate skips them.
  Future<List<WaitingPayment>> claimDue({
    required int nowMs,
    required int limit,
    required int leaseMs,
  });

  /// Stores [reading] as done. When the card is still as captured (not
  /// edited), its fields become [merge] of the stored card (BR-AIX-05).
  /// When [drop] holds for the stored card, it is dropped as "Not a payment"
  /// does, with the drop marker at [nowMs] (ADR 0025).
  Future<void> saveReading(
    String id,
    AiReading reading,
    WaitingPayment Function(WaitingPayment current) merge, {
    bool Function(WaitingPayment current)? drop,
    int nowMs = 0,
  });

  /// One more failed try; the next waits [AiReadingRules.retryDelay]. After
  /// [AiReadingRules.maxAttempts] the card keeps its regex reading for good.
  Future<void> markFailed(String id, {required int nowMs});
}

/// Starts a reading run outside the capture isolate (a workmanager task).
abstract interface class AiReadingScheduler {
  Future<void> schedule();
}

/// The holder's own names: My accounts labels and the profile name.
abstract interface class OwnNamesSource {
  Future<List<String>> names();
}
