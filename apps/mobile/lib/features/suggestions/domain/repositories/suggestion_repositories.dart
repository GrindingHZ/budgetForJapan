import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../entities/suggestion_inputs.dart';

/// Personal category memory, calculated from the saved payments (5.3).
abstract interface class SuggestionMemorySource {
  /// The rows of the memory query TR-SUG-02 for [key] and [type], payments at
  /// or after [sinceMs]. Live: an edit of a payment changes it at once.
  Stream<List<MemoryRow>> watch(String key, PaymentType type, int sinceMs);
}

/// The local cache of server answers and the queue of keys to ask (TR-SUG-03).
abstract interface class SuggestionCacheStore {
  /// The cached answer for [key] and [type] fetched at or after [freshSinceMs]
  /// (7 days, TR-SUG-03); null when there is none or it expired. Live.
  Stream<LookupAnswer?> watch(String key, PaymentType type, int freshSinceMs);

  /// The items of [items] with a cached answer fetched at or after [freshSinceMs].
  Future<Set<LookupItem>> fresh(Iterable<LookupItem> items, int freshSinceMs);

  /// The keys the capture worker queued (business keys, 12.3).
  Future<List<LookupItem>> queued();

  /// Stores the answers and takes their items off the queue, in one transaction.
  Future<void> store(
    List<LookupItem> asked,
    List<LookupAnswer> answers,
    int fetchedAtMs,
  );

  /// Takes [items] off the queue without an answer.
  Future<void> dequeue(Iterable<LookupItem> items);
}

/// The server lookup POST /v1/suggestions/lookup (TR-SUG-03). At most 50 items.
abstract interface class SuggestionLookupApi {
  Future<List<LookupAnswer>> lookup(List<LookupItem> items);
}

/// May the phone ask the server now? Signed in and online (BR-AIG-01).
abstract interface class LookupGate {
  Future<bool> allowed();
}

/// A card the user can see now (TR-SUG-03 "keys of visible cards").
class LookupCandidate {
  const LookupCandidate({
    required this.key,
    required this.type,
    required this.counterpartyClass,
  });

  final String key;
  final PaymentType type;
  final CounterpartyClass counterpartyClass;
}

/// The trigger side of the lookups: Check payments opens, the app resumes.
abstract interface class SuggestionLookups {
  /// Asks the server for the queued keys and the business keys of [visible]
  /// that have no answer from the last 7 days. Never throws.
  Future<void> refresh({Iterable<LookupCandidate> visible});

  /// App resume: runs [refresh] when the capture worker queued keys.
  Future<void> onResume();
}
