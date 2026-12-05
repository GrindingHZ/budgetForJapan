import 'package:decimal/decimal.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/utils/money.dart';
import '../entities/ai_reading.dart';
import '../entities/waiting_payment.dart';
import 'counterparty_class.dart';
import 'counterparty_classifier.dart';
import 'counterparty_key.dart';
import 'name_mask.dart';
import 'types.dart';

/// BR-AIX-05: how an AI reading changes a waiting payment. Pure.
abstract final class AiReadingRules {
  /// Tries per card before it keeps its regex reading for good.
  static const int maxAttempts = 5;

  /// Cards per request (the server takes at most 20).
  static const int batchSize = 20;

  /// How long a drain owns the cards it sent.
  static const Duration lease = Duration(minutes: 2);

  /// The wait after the [attempts]th failed try: 1, 5, 15, 60 minutes.
  static Duration retryDelay(int attempts) => switch (attempts) {
    <= 1 => const Duration(minutes: 1),
    2 => const Duration(minutes: 5),
    3 => const Duration(minutes: 15),
    _ => const Duration(hours: 1),
  };

  /// The card with [ai] stored and, unless the user already edited it, merged:
  /// - the regex amount stays; an amount of 0 takes the AI amount;
  /// - type, counterparty name and kind come from the AI when it is sure
  ///   enough (confidence ≥ [AppConstants.aiMinConfidence]); the user's own
  ///   shop/person setting for the new key still wins (BR-KEY-02);
  /// - own_account (or a name in My accounts) makes it an own transfer.
  /// The dedup key stays: it names the notification, not the reading.
  static WaitingPayment merge(
    WaitingPayment card,
    AiReading ai, {
    required CounterpartyClass? Function(String key) overrideFor,
    required Set<String> myAccountKeys,
  }) {
    var p = card.copyWith(aiStatus: AiReadStatus.done, ai: ai);
    if (card.edited) return p;
    final aiAmount = amountOf(ai);
    if (card.amount == Decimal.zero && aiAmount != null && ai.isPayment) {
      p = p.copyWith(amount: aiAmount);
    }
    if (!ai.isPayment || ai.confidence < AppConstants.aiMinConfidence) {
      return p;
    }
    final type = ai.type;
    if (type != null) {
      p = p.copyWith(
        type: type,
        directionUnclear: false,
        categoryId: type == card.type ? card.categoryId : null,
      );
    }
    final name = ai.counterparty?.trim() ?? '';
    final usableName = name.length >= 2 && !name.contains(NameMask.placeholder);
    final key = usableName ? CounterpartyKey.of(name) : p.counterpartyKey;
    if (usableName && key.isNotEmpty) {
      p = p.copyWith(merchant: name, counterpartyKey: key);
    }
    final override = p.counterpartyKey.isEmpty
        ? null
        : overrideFor(p.counterpartyKey);
    final counterpartyClass =
        override ??
        switch (ai.counterpartyKind) {
          AiCounterpartyKind.business => CounterpartyClass.business,
          AiCounterpartyKind.person ||
          AiCounterpartyKind.ownAccount => CounterpartyClass.person,
          AiCounterpartyKind.unknown =>
            usableName
                ? CounterpartyClassifier.classify(rawName: name)
                : p.counterpartyClass,
        };
    return p.copyWith(
      counterpartyClass: counterpartyClass,
      ownTransfer:
          card.ownTransfer ||
          ai.counterpartyKind == AiCounterpartyKind.ownAccount ||
          (p.counterpartyKey.isNotEmpty &&
              myAccountKeys.contains(p.counterpartyKey)),
    );
  }

  /// ADR 0025: the AI is sure a card no rule knew is not a payment, and the
  /// user has not touched it: it is dropped as "Not a payment" (no feedback).
  static bool dropsAsNotPayment(WaitingPayment card, AiReading ai) =>
      !ai.isPayment &&
      ai.confidence >= AppConstants.aiNotPaymentConfidence &&
      card.format == CaptureFormat.unknown &&
      !card.edited;

  /// The AI amount in ringgit, when it read one.
  static Decimal? amountOf(AiReading ai) {
    final sen = ai.amountSen;
    if (sen == null || sen <= 0) return null;
    return Money.fromText(
      '${sen ~/ 100}.${(sen % 100).toString().padLeft(2, '0')}',
    );
  }
}
