import 'package:decimal/decimal.dart';

import '../../../core/config/constants.dart';
import '../../capture/domain/entities/ai_reading.dart';
import '../../capture/domain/entities/waiting_payment.dart';
import '../../capture/domain/rules/ai_reading_rules.dart';
import '../../capture/domain/rules/top_up.dart';
import '../../capture/domain/rules/types.dart';
import '../../suggestions/domain/entities/suggestion_inputs.dart';

/// BR-CHK-05: a card is sure when the direction is clear, an exact rule read it,
/// it is not a top-up, it has a counterparty, and it has a picked category from
/// the card, memory or the crowd directory (an AI pick alone is not enough:
/// [aiPicked]).
bool isSure(
  WaitingPayment p, {
  required String? pickedCategoryId,
  bool aiPicked = false,
}) =>
    !p.directionUnclear &&
    p.format != CaptureFormat.unknown &&
    !looksLikeTopUp(p.rawNotificationText) &&
    (p.merchant ?? '').trim().isNotEmpty &&
    pickedCategoryId != null &&
    !aiPicked;

/// BR-CHK-06: Save all shows when 2 or more cards wait and every card is sure.
bool canSaveAll(List<bool> sure) => sure.length >= 2 && sure.every((s) => s);

/// BR-CHK-04: a direction-unclear card cannot be saved until the user picks a type.
bool canSave(WaitingPayment p) => !p.directionUnclear;

/// The category of the card's AI reading for the suggestion engine, when the
/// reading is a payment of the card's type (BR-AIG-03).
AiGuess? aiGuessOf(WaitingPayment p) {
  final ai = p.ai;
  final id = ai?.categoryId;
  if (ai == null || id == null || !ai.isPayment) return null;
  if (ai.type != null && ai.type != p.type) return null;
  return AiGuess(canonicalId: id, confidence: ai.confidence);
}

/// BR-AIX-05: the amount the AI read, when it differs from the card's ("AI
/// read RM X"). The card keeps its own amount.
Decimal? aiAmountHint(WaitingPayment p) {
  final ai = p.ai;
  if (ai == null || !ai.isPayment) return null;
  final amount = AiReadingRules.amountOf(ai);
  return amount == null || amount == p.amount ? null : amount;
}

/// ADR 0025: a card no rule knew stays hidden while its AI reading is
/// pending, for at most [AppConstants.aiReadingHold] after capture. A card
/// captured signed out is never pending, so it shows.
bool heldForAi(WaitingPayment p, {required int nowMs}) =>
    p.format == CaptureFormat.unknown &&
    p.aiStatus == AiReadStatus.pending &&
    nowMs - p.createdAt < AppConstants.aiReadingHold.inMilliseconds;

/// ADR 0025: no rule knew the card and no AI reading is back ("Unchecked").
bool isUnchecked(WaitingPayment p) =>
    p.format == CaptureFormat.unknown && p.aiStatus != AiReadStatus.done;

/// BR-AIX-05: the AI is sure this is not a payment. Only a hint: the card stays.
bool mightNotBePayment(WaitingPayment p) {
  final ai = p.ai;
  return ai != null &&
      !ai.isPayment &&
      ai.confidence >= AppConstants.aiNotPaymentConfidence;
}
