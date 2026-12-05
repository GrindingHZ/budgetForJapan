import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/entities/waiting_payment.dart';
import '../../domain/rules/counterparty_class.dart';
import '../../domain/rules/types.dart';

/// CaptureFormat as stored: known | unknown (12.4).
String formatToDb(CaptureFormat f) => f.name;

CaptureFormat formatFromDb(String v) =>
    v == 'unknown' ? CaptureFormat.unknown : CaptureFormat.known;

/// Drift row → domain (TR-ARC-02).
WaitingPayment waitingFromRow(PendingPaymentRow r) => WaitingPayment(
  id: r.id,
  amount: r.amount,
  currency: r.currency,
  merchant: r.merchant,
  type: PaymentType.fromWire(r.transactionType),
  sourcePackage: r.sourcePackage,
  rawNotificationText: r.rawNotificationText,
  postTime: r.notificationPostTime,
  notificationKey: r.notificationKey,
  dedupKey: r.dedupKey,
  format: formatFromDb(r.format),
  categoryId: r.categoryId,
  likelyPromotion: r.likelyPromotion,
  createdAt: r.createdAt,
  edited: r.edited,
  directionUnclear: r.directionUnclear,
  counterpartyKey: r.counterpartyKey,
  counterpartyClass: CounterpartyClass.fromWire(r.counterpartyClass),
  ownTransfer: r.ownTransfer,
  categoryHint: r.categoryHint,
  note: r.note,
  notificationTitle: r.notificationTitle,
  channel: r.channel,
  aiStatus: AiReadStatus.fromWire(r.aiStatus),
  ai: aiReadingFromRow(r),
);

/// The stored AI reading; null until one is back.
AiReading? aiReadingFromRow(PendingPaymentRow r) {
  final isPayment = r.aiIsPayment;
  final confidence = r.aiConfidence;
  if (isPayment == null || confidence == null) return null;
  final type = r.aiType;
  return AiReading(
    isPayment: isPayment,
    type: type == 'spent' || type == 'received'
        ? PaymentType.fromWire(type!)
        : null,
    amountSen: r.aiAmountSen,
    currency: r.aiCurrency,
    counterparty: r.aiCounterparty,
    counterpartyKind: AiCounterpartyKind.fromWire(r.aiCounterpartyKind),
    categoryId: r.aiCategoryId,
    confidence: confidence,
    templateId: r.templateId,
  );
}

/// The fields of a card the user (or a merged AI reading) can change. The
/// capture-time fields and the AI bookkeeping stay as stored.
PendingPaymentsCompanion editableFromWaiting(WaitingPayment p) =>
    PendingPaymentsCompanion(
      amount: Value(p.amount),
      merchant: Value(p.merchant),
      transactionType: Value(p.type.wireName),
      notificationPostTime: Value(p.postTime),
      dedupKey: Value(p.dedupKey),
      categoryId: Value(p.categoryId),
      edited: Value(p.edited),
      directionUnclear: Value(p.directionUnclear),
      counterpartyKey: Value(p.counterpartyKey),
      counterpartyClass: Value(p.counterpartyClass.wireName),
      ownTransfer: Value(p.ownTransfer),
      note: Value(p.note),
    );

/// An AI reading as columns.
PendingPaymentsCompanion aiReadingColumns(AiReading a) =>
    PendingPaymentsCompanion(
      aiIsPayment: Value(a.isPayment),
      aiType: Value(a.type?.wireName),
      aiAmountSen: Value(a.amountSen),
      aiCurrency: Value(a.currency),
      aiCounterparty: Value(a.counterparty),
      aiCounterpartyKind: Value(a.counterpartyKind.wireName),
      aiCategoryId: Value(a.categoryId),
      aiConfidence: Value(a.confidence),
      templateId: Value(a.templateId),
    );
