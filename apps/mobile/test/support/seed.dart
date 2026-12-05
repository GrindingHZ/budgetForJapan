import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:bolui/core/database/app_database.dart';

/// Inserts a waiting card straight into pending_payments.
Future<void> seedCard(
  AppDatabase db,
  String id, {
  String amount = '15.00',
  String? merchant = 'RESTORAN CONTOH',
  String type = 'spent',
  String format = 'known',
  String pkg = 'com.maybank2u.life',
  String text =
      'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.',
  int postTime = 1796011200000, // 30 Nov 2026 12:00 MYT
  String? categoryId,
  bool unclear = false,
  int createdAt = 1,
  String key = 'restoran contoh',
  String cls = 'business',
  String aiStatus = 'skipped',
  String? title,
  bool ownTransfer = false,
  String? channel,
  bool edited = false,
}) => db
    .into(db.pendingPayments)
    .insert(
      PendingPaymentsCompanion.insert(
        id: id,
        amount: Decimal.parse(amount),
        currency: 'MYR',
        merchant: Value(merchant),
        transactionType: type,
        sourcePackage: pkg,
        rawNotificationText: text,
        notificationPostTime: postTime,
        notificationKey: Value('n-$id'),
        dedupKey: 'dedup-$id',
        format: format,
        createdAt: createdAt,
        categoryId: Value(categoryId),
        directionUnclear: Value(unclear),
        counterpartyKey: Value(key),
        counterpartyClass: Value(cls),
        aiStatus: Value(aiStatus),
        notificationTitle: Value(title),
        ownTransfer: Value(ownTransfer),
        channel: Value(channel),
        edited: Value(edited),
      ),
    );

/// Inserts a saved payment.
Future<void> seedPayment(
  AppDatabase db,
  String id, {
  String amount = '12.50',
  String name = 'Jaya Grocer',
  String type = 'spent',
  int paidAt = 1796011200000,
  String? categoryId = 'groceries',
  String source = 'notification',
  bool ownTransfer = false,
}) => db
    .into(db.payments)
    .insert(
      PaymentsCompanion.insert(
        id: id,
        amount: Decimal.parse(amount),
        type: type,
        counterpartyName: Value(name),
        counterpartyKey: Value(name.toLowerCase()),
        paidAt: paidAt,
        source: source,
        sourcePackage: const Value('com.maybank2u.life'),
        rawNotificationText: Value('You have SPENT RM $amount AT $name'),
        dedupKey: 'd-$id',
        createdAt: paidAt,
        updatedAt: paidAt,
        categoryId: Value(categoryId),
        ownTransfer: Value(ownTransfer),
      ),
    );
