import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../default_categories.dart';

/// Schema migrations of [AppDatabase]. Version 1 is the first schema (12.4).
///
/// To change the schema: bump `schemaVersion`, add a `from < N` step here, dump
/// the schema (`dart run drift_dev schema dump lib/core/database/app_database.dart
/// drift_schemas/`) and extend test/core/database/database_test.dart.
Future<void> runMigrations(AppDatabase db, Migrator m, int from, int to) async {
  if (from < 2) await mergeRetiredCategories(db);
  if (from < 3) await addAiReading(db, m);
  if (from < 4) await addTemplates(db, m);
}

/// Version 4 (ADR 0025): learned templates, promotion channels, template
/// feedback, and the channel and template id of waiting payments. Like
/// version 3, a half-run step can run again.
Future<void> addTemplates(AppDatabase db, Migrator m) async {
  final have = {
    for (final r
        in await db.customSelect('PRAGMA table_info(pending_payments)').get())
      r.read<String>('name'),
  };
  for (final column in [
    db.pendingPayments.channel,
    db.pendingPayments.templateId,
  ]) {
    if (!have.contains(column.name)) {
      await m.addColumn(db.pendingPayments, column);
    }
  }
  await m.createTable(db.captureTemplates);
  await m.createIndex(db.idxCaptureTemplatesApp);
  await m.createTable(db.promoChannels);
  await m.createTable(db.templateFeedback);
}

/// Version 3 (ADR 0024): the AI reading columns of waiting payments, and the
/// suggestion cache without its AI columns. Cards that waited before the
/// update are never sent (aiStatus 'skipped' by default). Columns that are
/// already there are kept, so a half-run step can run again.
Future<void> addAiReading(AppDatabase db, Migrator m) async {
  final have = {
    for (final r
        in await db.customSelect('PRAGMA table_info(pending_payments)').get())
      r.read<String>('name'),
  };
  for (final column in [
    db.pendingPayments.notificationTitle,
    db.pendingPayments.aiStatus,
    db.pendingPayments.aiAttempts,
    db.pendingPayments.aiNextAttemptAt,
    db.pendingPayments.aiIsPayment,
    db.pendingPayments.aiType,
    db.pendingPayments.aiAmountSen,
    db.pendingPayments.aiCurrency,
    db.pendingPayments.aiCounterparty,
    db.pendingPayments.aiCounterpartyKind,
    db.pendingPayments.aiCategoryId,
    db.pendingPayments.aiConfidence,
  ]) {
    if (!have.contains(column.name)) {
      await m.addColumn(db.pendingPayments, column);
    }
  }
  // A cache: answers are asked again when a card shows.
  await db.customStatement('DROP TABLE IF EXISTS suggestion_cache');
  await m.createTable(db.suggestionCache);
}

/// Old default names of the defaults that stay (ADR 0022). A default the user
/// renamed keeps their name.
const _oldDefaultNames = <String, String>{
  'food': 'Food & Dining',
  'bills': 'Bills & Utilities',
  'savings': 'Savings & Investments',
  'refund': 'Refund',
};

/// Version 2 (ADR 0022): data only. Each retired default id becomes the default
/// it merged into, in payments, waiting cards, "Works like" links and pending
/// outbox changes. Synced rows keep their updatedAt and syncState: the server
/// migration makes the same change, so the next pull brings an equal copy and
/// nothing new is pushed. Server answers cached under the old ids are dropped.
Future<void> mergeRetiredCategories(AppDatabase db) => db.transaction(() async {
  for (final MapEntry(key: old, value: now) in retiredCategoryIds.entries) {
    final v = [Variable.withString(now), Variable.withString(old)];
    await db.customUpdate(
      'UPDATE payments SET categoryId = ? WHERE categoryId = ?',
      variables: v,
    );
    await db.customUpdate(
      'UPDATE pending_payments SET categoryId = ? WHERE categoryId = ?',
      variables: v,
    );
    await db.customUpdate(
      'UPDATE pending_payments SET categoryHint = ? WHERE categoryHint = ?',
      variables: v,
    );
    await db.customUpdate(
      'UPDATE categories SET canonicalId = ? WHERE canonicalId = ? AND id <> ?',
      variables: [...v, Variable.withString(old)],
    );
  }
  final retired = retiredCategoryIds.keys.map((id) => "'$id'").join(', ');
  await db.customUpdate('DELETE FROM categories WHERE id IN ($retired)');

  for (final (i, c) in defaultCategories.indexed) {
    final oldName = _oldDefaultNames[c.id];
    if (oldName != null) {
      await db.customUpdate(
        'UPDATE categories SET name = ? WHERE id = ? AND name = ?',
        variables: [
          Variable.withString(c.name),
          Variable.withString(c.id),
          Variable.withString(oldName),
        ],
      );
    }
    await db.customUpdate(
      'UPDATE categories SET sortOrder = ? WHERE id = ? AND isDefault = 1',
      variables: [Variable.withInt(i), Variable.withString(c.id)],
    );
  }
  await seedDefaults(db);

  await db.customUpdate('DELETE FROM suggestion_cache');

  final outbox = await db.select(db.syncOutbox).get();
  for (final row in outbox) {
    if (row.entity == 'category' &&
        retiredCategoryIds.containsKey(row.entityId)) {
      await (db.delete(
        db.syncOutbox,
      )..where((t) => t.seq.equals(row.seq))).go();
      continue;
    }
    final payload = (jsonDecode(row.payloadJson) as Map)
        .cast<String, Object?>();
    final data = (payload['data'] as Map?)?.cast<String, Object?>();
    if (data == null) continue;
    var changed = false;
    for (final field in const ['categoryId', 'canonicalId']) {
      final now = retiredCategoryIds[data[field]];
      if (now != null) {
        data[field] = now;
        changed = true;
      }
    }
    if (row.entity == 'category') {
      final index = defaultCategories.indexWhere((c) => c.id == row.entityId);
      if (index >= 0) {
        final c = defaultCategories[index];
        if (data['name'] == _oldDefaultNames[c.id]) data['name'] = c.name;
        data['sortOrder'] = index;
        changed = true;
      }
    }
    if (!changed) continue;
    payload['data'] = data;
    await (db.update(db.syncOutbox)..where((t) => t.seq.equals(row.seq))).write(
      SyncOutboxCompanion(payloadJson: Value(jsonEncode(payload))),
    );
  }
});
