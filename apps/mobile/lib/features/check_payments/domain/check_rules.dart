import '../../capture/domain/entities/waiting_payment.dart';
import '../../capture/domain/rules/top_up.dart';
import '../../capture/domain/rules/types.dart';

/// BR-CHK-05: a card is sure when the direction is clear, an exact rule read it,
/// it is not a top-up, it has a counterparty, and it has a picked category from
/// the card, memory or the crowd directory (an AI option alone is not enough).
bool isSure(WaitingPayment p, {required String? pickedCategoryId}) =>
    !p.directionUnclear &&
    p.format != CaptureFormat.unknown &&
    !looksLikeTopUp(p.rawNotificationText) &&
    (p.merchant ?? '').trim().isNotEmpty &&
    pickedCategoryId != null;

/// BR-CHK-06: Save all shows when 2 or more cards wait and every card is sure.
bool canSaveAll(List<bool> sure) => sure.length >= 2 && sure.every((s) => s);

/// BR-CHK-04: a direction-unclear card cannot be saved until the user picks a type.
bool canSave(WaitingPayment p) => !p.directionUnclear;
