import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/clock.dart';
import '../../domain/entities/capture_template.dart';
import '../../domain/repositories/template_repositories.dart';
import '../mappers/template_mapper.dart';

/// capture_templates, promo_channels and template_feedback (ADR 0025). The
/// fetch cursor is a sync_state row, like the sync pull cursor.
class DriftTemplateStore implements TemplateStore {
  DriftTemplateStore(this._db, {required Clock clock}) : _clock = clock;

  final AppDatabase _db;
  final Clock _clock;

  /// sync_state key of the next `since`.
  static const sinceKey = 'templatesSince';

  @override
  Future<List<CaptureTemplate>> trustedFor(String app) async => [
    for (final r
        in await (_db.select(_db.captureTemplates)
              ..where((t) => t.app.equals(app))
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
            .get())
      templateFromRow(r),
  ];

  @override
  Future<bool> isPromoChannel(String app, String channel) async =>
      await (_db.select(_db.promoChannels)
            ..where((t) => t.app.equals(app) & t.channel.equals(channel)))
          .getSingleOrNull() !=
      null;

  @override
  Future<String?> since() async => (await (_db.select(
    _db.syncState,
  )..where((t) => t.key.equals(sinceKey))).getSingleOrNull())?.value;

  @override
  Future<void> apply(TemplateUpdate update) => _db.transaction(() async {
    await _db.batch((b) {
      b.insertAllOnConflictUpdate(_db.captureTemplates, [
        for (final t in update.trusted) templateToRow(t),
      ]);
      if (update.rejected.isNotEmpty) {
        b.deleteWhere(_db.captureTemplates, (t) => t.id.isIn(update.rejected));
      }
      b.deleteAll(_db.promoChannels);
      b.insertAll(_db.promoChannels, [
        for (final c in update.promoChannels)
          PromoChannelRow(app: c.app, channel: c.channel),
      ], mode: InsertMode.insertOrIgnore);
      final next = update.serverTime;
      if (next != null) {
        b.insert(
          _db.syncState,
          SyncStateRow(key: sinceKey, value: next),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  });

  @override
  Future<void> queueFeedback(String templateId, {required bool isPayment}) =>
      _db
          .into(_db.templateFeedback)
          .insert(
            TemplateFeedbackRow(
              templateId: templateId,
              isPayment: isPayment,
              createdAt: _clock.nowMs(),
            ),
            mode: InsertMode.insertOrReplace,
          );

  @override
  Future<List<TemplateVote>> feedback({required int limit}) async => [
    for (final r
        in await (_db.select(_db.templateFeedback)
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
              ..limit(limit))
            .get())
      TemplateVote(
        templateId: r.templateId,
        isPayment: r.isPayment,
        createdAt: r.createdAt,
      ),
  ];

  @override
  Future<void> removeFeedback(List<TemplateVote> sent) =>
      _db.transaction(() async {
        for (final v in sent) {
          await (_db.delete(_db.templateFeedback)..where(
                (t) =>
                    t.templateId.equals(v.templateId) &
                    t.isPayment.equals(v.isPayment) &
                    t.createdAt.equals(v.createdAt),
              ))
              .go();
        }
      });
}
