import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/sync/domain/entities/sync_models.dart';
import 'package:bolui/features/sync/domain/repositories/sync_repositories.dart';

/// One stored record of the fake server.
class _Stored {
  _Stored({
    required this.entity,
    required this.id,
    required this.updatedAtMs,
    required this.deviceId,
    required this.deletedAtMs,
    required this.data,
    required this.seq,
    required this.version,
  });

  final String entity;
  final String id;
  int updatedAtMs;
  String deviceId;
  int? deletedAtMs;
  Map<String, Object?> data;
  int seq;
  int version;

  SyncRecord toRecord() => SyncRecord(
    entity: entity,
    id: id,
    updatedAtMs: updatedAtMs,
    deletedAtMs: deletedAtMs,
    data: data,
    changeSeq: '$seq',
  );
}

/// An in-memory server with the rules of spec 13.6 (TR-SYN-10/11/12/13):
/// last write wins with a deviceId tiebreak, unknown categories rejected,
/// pull by change seq, a tombstone window for fullResync.
class FakeSyncServer {
  final _rows = <String, _Stored>{};
  int _seq = 0;

  /// Category ids known to the account (defaults + pushed customs).
  final knownCategories = <String>{
    'food',
    'transport',
    'shopping',
    'bills',
    'groceries',
    'other',
    'salary',
    'other_income',
  };

  /// A pull with `since` below this asks for a full re-pull (TR-SYN-06).
  int tombstoneWatermark = 0;

  /// The clock of the server (TR-SYN-11 clamp).
  int nowMs = DateTime.utc(2026, 11, 30, 4).millisecondsSinceEpoch;

  static String _k(String entity, String id) => '$entity/$id';

  SyncRecord? record(String entity, String id) =>
      _rows[_k(entity, id)]?.toRecord();

  int get count => _rows.length;

  /// Seeds a server row as if pushed from another phone.
  void put(
    String entity,
    String id,
    Map<String, Object?> data, {
    required int updatedAtMs,
    String deviceId = 'server-seed',
    int? deletedAtMs,
  }) {
    final k = _k(entity, id);
    final s = ++_seq;
    _rows[k] = _Stored(
      entity: entity,
      id: id,
      updatedAtMs: updatedAtMs,
      deviceId: deviceId,
      deletedAtMs: deletedAtMs,
      data: data,
      seq: s,
      version: (_rows[k]?.version ?? 0) + 1,
    );
    if (entity == 'category') knownCategories.add(id);
  }

  List<PushResult> push(String deviceId, List<OutboxEntry> changes) {
    final out = <PushResult>[];
    for (final c in changes) {
      final p = c.payload;
      final id = p['id']! as String;
      final entity = p['entity']! as String;
      var updated = DateTime.parse(
        p['updatedAt']! as String,
      ).millisecondsSinceEpoch;
      if (updated - nowMs > 5 * 60 * 1000) updated = nowMs; // TR-SYN-11
      final data = (p['data'] as Map?)?.cast<String, Object?>() ?? const {};
      final delete = p['op'] == 'delete';
      if (entity == 'payment' && !delete) {
        final cat = data['categoryId'];
        if (cat is String && !knownCategories.contains(cat)) {
          out.add(
            PushResult(
              id: id,
              entity: entity,
              status: PushStatus.rejected,
              errorCode: 'VALIDATION_FAILED',
              errorMessage: 'categoryId $cat is not a known category',
            ),
          );
          continue;
        }
      }
      final stored = _rows[_k(entity, id)];
      final apply =
          stored == null ||
          updated > stored.updatedAtMs ||
          (updated == stored.updatedAtMs &&
              deviceId.compareTo(stored.deviceId) > 0);
      final same =
          stored != null &&
          updated == stored.updatedAtMs &&
          deviceId == stored.deviceId;
      if (same) {
        out.add(PushResult(id: id, entity: entity, status: PushStatus.applied));
        continue;
      }
      if (!apply) {
        out.add(
          PushResult(
            id: id,
            entity: entity,
            status: PushStatus.stale,
            record: stored.toRecord(),
          ),
        );
        continue;
      }
      put(
        entity,
        id,
        delete ? (stored?.data ?? data) : data,
        updatedAtMs: updated,
        deviceId: deviceId,
        deletedAtMs: delete ? updated : null,
      );
      out.add(PushResult(id: id, entity: entity, status: PushStatus.applied));
    }
    return out;
  }

  PullPage pull(String? since, int limit) {
    final from = since == null ? 0 : int.parse(since.split('.').first);
    if (since != null && from < tombstoneWatermark) {
      return const PullPage(
        changes: [],
        nextCursor: '0',
        hasMore: false,
        fullResync: true,
      );
    }
    final rows = _rows.values.where((r) => r.seq > from).toList()
      ..sort((a, b) => a.seq.compareTo(b.seq));
    final page = rows.take(limit).toList();
    return PullPage(
      changes: [for (final r in page) r.toRecord()],
      nextCursor: page.isEmpty ? (since ?? '0') : '${page.last.seq}',
      hasMore: rows.length > limit,
      fullResync: false,
    );
  }

  /// Removes tombstones and moves the watermark (TR-SYN-06).
  void purgeTombstones() {
    _rows.removeWhere((_, r) => r.deletedAtMs != null);
    tombstoneWatermark = _seq;
  }

  /// Drops a row as if purged long ago (for reconcile tests).
  void forget(String entity, String id) => _rows.remove(_k(entity, id));
}

/// One phone's [SyncApi] against a [FakeSyncServer].
class FakeSyncApi implements SyncApi {
  FakeSyncApi(this.server);

  final FakeSyncServer server;

  /// Throws a NetworkFailure while true.
  bool offline = false;

  /// Throws this status as an ApiFailure while set (5xx, 426, …).
  int? failStatus;

  int pushes = 0;
  int pulls = 0;
  final pullSince = <String?>[];
  final putDevices = <String>[];
  final deletedDevices = <String>[];

  /// Runs before a push is applied (to edit a row while it is in flight).
  Future<void> Function()? beforePush;

  void _check() {
    if (offline) throw const NetworkFailure('offline');
    final s = failStatus;
    if (s != null) {
      throw ApiFailure(
        s == 426 ? 'UPGRADE_REQUIRED' : (s >= 500 ? 'INTERNAL' : 'FORBIDDEN'),
        statusCode: s,
      );
    }
  }

  @override
  Future<List<PushResult>> push(
    String deviceId,
    List<OutboxEntry> changes,
  ) async {
    _check();
    pushes++;
    final hook = beforePush;
    if (hook != null) {
      beforePush = null;
      await hook();
    }
    return server.push(deviceId, changes);
  }

  @override
  Future<PullPage> pull({String? since, required int limit}) async {
    _check();
    pulls++;
    pullSince.add(since);
    return server.pull(since, limit);
  }

  @override
  Future<void> putDevice(
    String deviceId, {
    String? fcmToken,
    required String appVersion,
  }) async {
    _check();
    putDevices.add(deviceId);
  }

  @override
  Future<void> deleteDevice(String deviceId) async {
    _check();
    deletedDevices.add(deviceId);
  }
}
