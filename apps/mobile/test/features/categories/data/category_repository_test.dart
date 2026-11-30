import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/categories/data/repositories/category_repository_impl.dart';
import 'package:bolui/features/categories/domain/entities/category.dart';
import 'package:bolui/features/categories/domain/rules/category_rules.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

import '../../../support/harness.dart';
import '../../../support/test_db.dart';

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late CategoryRepositoryImpl repo;

  setUp(() {
    db = memoryDb();
    clock = FixedClock(testNow);
    repo = CategoryRepositoryImpl(
      db,
      OutboxWriter(db, clock),
      ids: SequentialIdGenerator('cat-'),
    );
  });
  tearDown(() => db.close());

  Future<Map<String, Object?>> outboxData(String id) async {
    final row = await (db.select(
      db.syncOutbox,
    )..where((t) => t.entityId.equals(id))).getSingle();
    expect(row.entity, 'category');
    return (jsonDecode(row.payloadJson) as Map<String, Object?>);
  }

  test(
    'BR-CAT-04 add: a custom Spent category with Works like gets the canonical id, through the outbox',
    () async {
      final c = await repo.add(
        const NewCategory(
          name: '  Mamak  ',
          type: PaymentType.spent,
          bucket: Bucket.wants,
          worksLike: 'food',
        ),
      );
      expect(c.id, 'cat-1');
      expect(c.name, 'Mamak');
      expect(c.canonicalId, 'food');
      expect(c.isDefault, isFalse);
      expect(c.bucket, Bucket.wants);
      expect(c.colorHex, '#E5483B'); // the colour of Food
      final payload = await outboxData('cat-1');
      expect(payload['op'], 'upsert');
      expect((payload['data'] as Map)['canonicalId'], 'food');
      final row = await db.categoryById('cat-1').getSingle();
      expect(row.syncState, 'dirty');
      expect(row.updatedAt, clock.nowMs());
    },
  );

  test(
    'BR-CAT-04 a personal category has no canonical id; a Received one has no bucket',
    () async {
      final c = await repo.add(
        const NewCategory(
          name: 'Duit raya',
          type: PaymentType.received,
          bucket: Bucket.needs,
          countsAsIncome: true,
        ),
      );
      expect(c.canonicalId, isNull);
      expect(c.bucket, isNull);
      expect(c.countsAsIncome, isTrue);
      expect(
        (await repo.pickable(PaymentType.received)).map((x) => x.id),
        contains(c.id),
      );
      expect(
        (await repo.pickable(PaymentType.spent)).map((x) => x.id),
        isNot(contains(c.id)),
      );
    },
  );

  test(
    'BR-CAT-04 duplicate names and a wrong Works like are refused',
    () async {
      await expectLater(
        repo.add(
          const NewCategory(name: 'FOOD & DINING', type: PaymentType.spent),
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.add(
          const NewCategory(
            name: 'X',
            type: PaymentType.spent,
            worksLike: 'salary',
          ),
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.add(NewCategory(name: 'x' * 31, type: PaymentType.spent)),
        throwsA(isA<ValidationFailure>()),
      );
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );

  test('BR-CAT-05 rename any category, defaults included', () async {
    await repo.rename('food', 'Makan');
    expect((await repo.byId('food'))!.name, 'Makan');
    expect((await outboxData('food'))['op'], 'upsert');
    await expectLater(
      repo.rename('food', 'groceries'),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test(
    'BR-CAT-02 move a Spent category to another bucket; a Received one has none',
    () async {
      await repo.setBucket('food', Bucket.needs);
      expect((await repo.byId('food'))!.bucket, Bucket.needs);
      expect(((await outboxData('food'))['data'] as Map)['bucket'], 'needs');
      await expectLater(
        repo.setBucket('salary', Bucket.needs),
        throwsA(isA<ValidationFailure>()),
      );
    },
  );

  test('BR-CAT-03 Counts as income of a Received category', () async {
    await repo.setCountsAsIncome('refund', true);
    expect((await repo.byId('refund'))!.countsAsIncome, isTrue);
    await expectLater(
      repo.setCountsAsIncome('food', true),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test(
    'BR-CAT-05 archive a custom category only; defaults cannot be archived',
    () async {
      final c = await repo.add(
        const NewCategory(name: 'Mamak', type: PaymentType.spent),
      );
      await repo.archive(c.id);
      expect((await repo.byId(c.id))!.archived, isTrue);
      expect(
        (await repo.pickable(PaymentType.spent)).map((x) => x.id),
        isNot(contains(c.id)),
      );
      // Archived ones stay in the list (past payments keep them).
      expect((await repo.all()).map((x) => x.id), contains(c.id));
      await repo.restore(c.id);
      expect((await repo.byId(c.id))!.archived, isFalse);
      await expectLater(
        repo.archive('food'),
        throwsA(isA<ValidationFailure>()),
      );
    },
  );

  test(
    'BR-CAT-04 Works like can change on a custom category, never on a default',
    () async {
      final c = await repo.add(
        const NewCategory(name: 'Mamak', type: PaymentType.spent),
      );
      await repo.setWorksLike(c.id, 'food');
      expect((await repo.byId(c.id))!.canonicalId, 'food');
      await repo.setWorksLike(c.id, null);
      expect((await repo.byId(c.id))!.canonicalId, isNull);
      await expectLater(
        repo.setWorksLike('food', 'groceries'),
        throwsA(isA<ValidationFailure>()),
      );
    },
  );

  test(
    'the repository has no delete: defaults are never deleted (BR-CAT-05)',
    () async {
      expect((await repo.all()).where((c) => c.isDefault), hasLength(17));
    },
  );
}
