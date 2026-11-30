import '../../../../core/database/app_database.dart';
import '../../../payments/domain/entities/payment_type.dart';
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
);

/// Domain → drift row.
PendingPaymentRow rowFromWaiting(WaitingPayment p) => PendingPaymentRow(
  id: p.id,
  amount: p.amount,
  currency: p.currency,
  merchant: p.merchant,
  transactionType: p.type.wireName,
  sourcePackage: p.sourcePackage,
  rawNotificationText: p.rawNotificationText,
  notificationPostTime: p.postTime,
  notificationKey: p.notificationKey,
  dedupKey: p.dedupKey,
  format: formatToDb(p.format),
  categoryId: p.categoryId,
  likelyPromotion: p.likelyPromotion,
  createdAt: p.createdAt,
  edited: p.edited,
  directionUnclear: p.directionUnclear,
  counterpartyKey: p.counterpartyKey,
  counterpartyClass: p.counterpartyClass.wireName,
  ownTransfer: p.ownTransfer,
  categoryHint: p.categoryHint,
  note: p.note,
);
