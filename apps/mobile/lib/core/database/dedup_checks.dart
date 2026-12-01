import 'package:decimal/decimal.dart';

import '../config/constants.dart';
import '../utils/money.dart';
import 'app_database.dart';

/// BR-DUP-03: the amount check looks 5 minutes before and after, inclusive.
final int amountDedupWindowMs = AppConstants.sameAmountWindow.inMilliseconds;

/// A forced card has a key with this prefix, so the duplicate check skips it (Koban).
const forcedDedupPrefix = 'forced:';

/// The drop key. Some apps use one notification key for every payment,
/// so the key has the post time too (Koban).
String? dropKey(String? notificationKey, int postTime) =>
    notificationKey == null ? null : '$notificationKey@$postTime';

extension AppDatabaseDedup on AppDatabase {
  /// True when a saved payment already covers this payment (Koban hasExpenseFor):
  /// BR-DUP-01 the same notification, BR-DUP-02 the same dedup key from 30
  /// minutes before [postTime], or BR-DUP-03 the same amount and type in the
  /// ±5-minute window (Received: also the same counterparty name).
  /// [type] is the stored type: spent | received.
  Future<bool> hasPaymentFor({
    required Decimal amount,
    required String type,
    required String? merchant,
    required int postTime,
    required String dedupKey,
    required String? notificationKey,
  }) async {
    if (notificationKey != null &&
        await findPaymentByNotificationKey(
              notificationKey,
              postTime,
            ).getSingleOrNull() !=
            null) {
      return true;
    }
    final lookback = postTime - AppConstants.dedupBucket.inMilliseconds;
    if (await findPaymentByDedupKeySince(
          dedupKey,
          lookback,
        ).getSingleOrNull() !=
        null) {
      return true;
    }
    return await findPaymentByAmountInWindow(
          Money.round(amount),
          type,
          // Two transfers of one amount from different senders are not duplicates.
          type == 'received' ? 1 : 0,
          merchant ?? '',
          postTime - amountDedupWindowMs,
          postTime + amountDedupWindowMs,
        ).getSingleOrNull() !=
        null;
  }
}
