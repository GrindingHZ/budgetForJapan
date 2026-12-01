import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/features/sync/data/mappers/sync_mappers.dart';
import 'package:bolui/features/sync/data/models/sync_dto.dart';
import 'package:bolui/features/sync/domain/entities/sync_models.dart';

import '../../support/sync_phone.dart';

void main() {
  final now = DateTime.utc(2026, 11, 30, 4, 12, 9, 120).millisecondsSinceEpoch;

  test('payment row → wire → row is the same (money "12.50", ISO UTC)', () {
    final row = paymentRow(
      'p1',
      amount: '12.5',
      note: 'kopi',
      now: now,
    ).copyWith(syncState: 'synced');
    final wire = SyncMappers.paymentToWire(row);
    expect(wire['amount'], '12.50');
    expect(wire['paidAt'], '2026-11-30T04:11:09.120Z');
    expect(wire.containsKey('notificationKey'), isFalse);
    final back = SyncMappers.paymentFromWire(
      id: 'p1',
      updatedAtMs: now,
      deletedAtMs: null,
      data: {...wire, 'createdAt': SyncMappers.iso(now)},
      existing: row,
    );
    expect(back, row);
  });

  test('category, plan targets and my account round-trip', () {
    final c = CategoryRow(
      id: 'c-uuid',
      name: 'Kopi',
      type: 'spent',
      bucket: 'wants',
      countsAsIncome: false,
      canonicalId: 'food',
      colorHex: '#E5483B',
      isDefault: false,
      archived: true,
      sortOrder: 7,
      updatedAt: now,
      deletedAt: null,
      syncState: 'synced',
    );
    expect(
      SyncMappers.categoryFromWire(
        id: c.id,
        updatedAtMs: now,
        deletedAtMs: null,
        data: SyncMappers.categoryToWire(c),
      ),
      c,
    );
    final t = PlanTargetRow(
      id: 'plan',
      needsPct: 60,
      wantsPct: 20,
      savingsPct: 20,
      updatedAt: now,
      syncState: 'synced',
    );
    expect(
      SyncMappers.planTargetsFromWire(
        id: 'plan',
        updatedAtMs: now,
        data: SyncMappers.planTargetsToWire(t),
      ),
      t,
    );
    final a = MyAccountRow(
      id: 'a-uuid',
      counterpartyKey: 'tng ewallet',
      label: 'TNG EWALLET',
      updatedAt: now,
      deletedAt: null,
      syncState: 'synced',
    );
    expect(
      SyncMappers.myAccountFromWire(
        id: a.id,
        updatedAtMs: now,
        deletedAtMs: null,
        data: SyncMappers.myAccountToWire(a),
      ),
      a,
    );
  });

  test(
    'counterparty override: wire key "class" is local counterpartyClass',
    () {
      final o = CounterpartyOverrideRow(
        counterpartyKey: 'ali bin abu',
        counterpartyClass: 'person',
        updatedAt: now,
        syncState: 'synced',
      );
      final wire = SyncMappers.counterpartyOverrideToWire(o);
      expect(wire, {'counterpartyKey': 'ali bin abu', 'class': 'person'});
      expect(
        SyncMappers.counterpartyOverrideFromWire(
          id: 'ali bin abu',
          updatedAtMs: now,
          data: {'class': 'person'},
        ),
        o,
      );
    },
  );

  test('push body has the SyncChangeDto fields; a delete sends no data', () {
    OutboxEntry e(String op) => OutboxEntry(
      seq: 1,
      entity: 'payment',
      entityId: 'p1',
      op: op,
      updatedAtMs: now,
      payload: {
        'entity': 'payment',
        'op': op,
        'id': 'p1',
        'updatedAt': SyncMappers.iso(now),
        'data': {'amount': '1.00'},
      },
    );
    final body = SyncDto.pushBody('dev-1', [e('upsert'), e('delete')]);
    final changes = (body['changes']! as List).cast<Map<String, Object?>>();
    expect(body['deviceId'], 'dev-1');
    expect(changes[0].keys, ['entity', 'op', 'id', 'updatedAt', 'data']);
    expect(changes[1].containsKey('data'), isFalse);
  });

  test('pull page keeps the cursor as an opaque string', () {
    final page = SyncDto.pullResponse({
      'changes': [
        {
          'entity': 'plan_targets',
          'id': 'plan',
          'updatedAt': '2026-11-30T04:12:09.120Z',
          'deletedAt': null,
          'version': 3,
          'changeSeq': '1234',
          'data': {'needsPct': 50, 'wantsPct': 30, 'savingsPct': 20},
        },
      ],
      'nextCursor': '1234.5678',
      'hasMore': true,
      'fullResync': false,
    });
    expect(page.nextCursor, '1234.5678');
    expect(page.hasMore, isTrue);
    expect(page.changes.single.updatedAtMs, now);
  });

  test('push results: stale carries the record, rejected the error code', () {
    final r = SyncDto.pushResponse({
      'results': [
        {
          'id': 'p1',
          'entity': 'payment',
          'status': 'stale',
          'serverVersion': 4,
          'record': {
            'entity': 'payment',
            'id': 'p1',
            'updatedAt': '2026-11-30T04:12:09.120Z',
            'deletedAt': '2026-11-30T04:12:09.120Z',
            'version': 4,
            'changeSeq': '9',
            'data': <String, Object?>{},
          },
        },
        {
          'id': 'p2',
          'entity': 'payment',
          'status': 'rejected',
          'serverVersion': null,
          'error': {'code': 'VALIDATION_FAILED', 'message': 'm', 'details': {}},
        },
      ],
    });
    expect(r[0].status, PushStatus.stale);
    expect(r[0].record!.isTombstone, isTrue);
    expect(r[1].status, PushStatus.rejected);
    expect(r[1].errorCode, 'VALIDATION_FAILED');
  });
}
