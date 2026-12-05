import '../entities/ai_reading.dart';
import '../entities/capture_input.dart';
import '../rules/counterparty_class.dart';
import '../rules/counterparty_classifier.dart';
import '../rules/counterparty_key.dart';
import '../rules/own_transfer.dart';
import '../rules/payment_rules.dart';

/// 12.3 (new): the key (BR-KEY-01), the class (BR-KEY-02) and own transfer
/// (BR-OWN-01) of a matched notification. [ai] is the reading of a learned
/// template (ADR 0025): own_account makes it an own transfer and nothing is
/// sent. Pure.
CaptureInput buildCaptureInput({
  required Matched match,
  required String rawText,
  required String sourcePackage,
  required int postTime,
  required String? notificationKey,
  required CounterpartyClass? Function(String key) overrideFor,
  required Set<String> myAccountKeys,
  required bool signedIn,
  String? title,
  String? channel,
  AiReading? ai,
}) {
  final parsed = match.expense;
  final key = CounterpartyKey.of(parsed.merchant);
  final counterpartyClass = CounterpartyClassifier.classify(
    rawName: parsed.merchant,
    kind: match.kind,
    override: key.isEmpty ? null : overrideFor(key),
  );
  return CaptureInput(
    parsed: parsed,
    format: match.format,
    rawText: rawText,
    sourcePackage: sourcePackage,
    postTime: postTime,
    notificationKey: notificationKey,
    counterpartyKey: key,
    counterpartyClass: counterpartyClass,
    ownTransfer:
        ai?.counterpartyKind == AiCounterpartyKind.ownAccount ||
        isOwnTransfer(
          text: rawText,
          counterpartyKey: key,
          myAccountKeys: myAccountKeys,
        ),
    categoryHint: match.categoryHint,
    enqueueLookup:
        signedIn &&
        key.isNotEmpty &&
        counterpartyClass == CounterpartyClass.business,
    title: title,
    sendToAi: signedIn && ai == null,
    channel: channel,
    ai: ai,
  );
}
