import '../../../../core/database/app_database.dart';
import '../../../../core/database/sync_entities.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../capture/domain/rules/types.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/payment_type.dart';

/// Drift row → domain (TR-ARC-02).
Payment paymentFromRow(PaymentRow r) => Payment(
  id: r.id,
  amount: r.amount,
  currency: r.currency,
  type: PaymentType.fromWire(r.type),
  ownTransfer: r.ownTransfer,
  counterpartyName: r.counterpartyName,
  counterpartyKey: r.counterpartyKey,
  counterpartyClass: CounterpartyClass.fromWire(r.counterpartyClass),
  categoryId: r.categoryId,
  note: r.note,
  paidAt: r.paidAt,
  source: PaymentSource.fromWire(r.source),
  sourcePackage: r.sourcePackage,
  rawNotificationText: r.rawNotificationText,
  notificationKey: r.notificationKey,
  dedupKey: r.dedupKey,
  captureFormat: r.captureFormat == 'unknown'
      ? CaptureFormat.unknown
      : CaptureFormat.known,
  edited: r.edited,
  hiddenFromLeaderboards: r.hiddenFromLeaderboards,
  createdAt: r.createdAt,
  updatedAt: r.updatedAt,
  deletedAt: r.deletedAt,
  synced: r.syncState == SyncStates.synced,
);

/// Domain → drift row. The OutboxWriter stamps updatedAt and syncState.
PaymentRow rowFromPayment(Payment p) => PaymentRow(
  id: p.id,
  amount: p.amount,
  currency: p.currency,
  type: p.type.wireName,
  ownTransfer: p.ownTransfer,
  counterpartyName: p.counterpartyName,
  counterpartyKey: p.counterpartyKey,
  counterpartyClass: p.counterpartyClass.wireName,
  categoryId: p.categoryId,
  note: p.note,
  paidAt: p.paidAt,
  source: p.source.wireName,
  sourcePackage: p.sourcePackage,
  rawNotificationText: p.rawNotificationText,
  notificationKey: p.notificationKey,
  dedupKey: p.dedupKey,
  captureFormat: p.captureFormat.name,
  edited: p.edited,
  hiddenFromLeaderboards: p.hiddenFromLeaderboards,
  createdAt: p.createdAt,
  updatedAt: p.updatedAt,
  deletedAt: p.deletedAt,
  syncState: p.synced ? SyncStates.synced : SyncStates.dirty,
);
