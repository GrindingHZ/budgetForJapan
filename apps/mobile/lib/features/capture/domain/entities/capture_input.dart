import '../rules/counterparty_class.dart';
import 'ai_reading.dart';
import '../rules/parsed_expense.dart';
import '../rules/types.dart';

/// Everything [PendingPaymentRepository.capture] needs for one notification.
/// The capture worker builds it with [buildCaptureInput].
class CaptureInput {
  const CaptureInput({
    required this.parsed,
    required this.format,
    required this.rawText,
    required this.sourcePackage,
    required this.postTime,
    required this.notificationKey,
    required this.counterpartyKey,
    required this.counterpartyClass,
    required this.ownTransfer,
    this.categoryHint,
    this.enqueueLookup = false,
    this.title,
    this.sendToAi = false,
    this.channel,
    this.ai,
  });

  final ParsedExpense parsed;
  final CaptureFormat format;
  final String rawText;
  final String sourcePackage;
  final int postTime;
  final String? notificationKey;
  final String counterpartyKey;
  final CounterpartyClass counterpartyClass;
  final bool ownTransfer;
  final String? categoryHint;

  /// True when the key goes to suggestion_lookup_queue (business + signed in, 12.3).
  final bool enqueueLookup;

  /// The notification title (Google Wallet puts the shop there).
  final String? title;

  /// BR-AIX-01: captured while signed in, so the AI may read it.
  final bool sendToAi;

  /// The notification channel id (ADR 0025).
  final String? channel;

  /// A reading the card already has: a learned template read it (ADR 0025).
  /// The card is stored with its AI reading done and is not sent.
  final AiReading? ai;
}
