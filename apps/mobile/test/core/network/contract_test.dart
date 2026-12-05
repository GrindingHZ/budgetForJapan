import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/network/api_error.dart';
import 'package:bolui/core/network/api_paths.dart';
import 'package:bolui/features/auth/data/models/me_dto.dart';
import 'package:bolui/features/capture/data/models/extract_dto.dart';
import 'package:bolui/features/capture/data/models/templates_dto.dart';
import 'package:bolui/features/capture/domain/entities/capture_template.dart';
import 'package:bolui/features/capture/domain/repositories/ai_reading_repositories.dart';
import 'package:bolui/features/sync/data/mappers/sync_mappers.dart';
import 'package:bolui/features/sync/data/models/sync_dto.dart';
import 'package:bolui/features/sync/domain/entities/sync_models.dart';

import '../../support/sync_phone.dart';

/// ADR 0004: the hand-written client is checked against the committed
/// contract packages/api-contract/openapi.json.
void main() {
  final spec =
      jsonDecode(
            File('../../packages/api-contract/openapi.json').readAsStringSync(),
          )
          as Map<String, Object?>;
  final paths = (spec['paths']! as Map).cast<String, Map<String, Object?>>();
  final schemas = ((spec['components']! as Map)['schemas']! as Map)
      .cast<String, Map<String, Object?>>();

  Set<String> props(String schema) =>
      ((schemas[schema] ??
                      (throw StateError(
                        'No schema $schema in the contract',
                      )))['properties']
                  as Map? ??
              const {})
          .keys
          .cast<String>()
          .toSet();
  Set<String> required(String schema) =>
      ((schemas[schema]!['required'] as List?) ?? const [])
          .cast<String>()
          .toSet();

  String norm(String p) => p.replaceAll(RegExp(r'\{[^}]+\}'), '{}');
  final contract = {for (final p in paths.keys) norm(p): p};

  // ADR 0025: the server branch adds these. Until openapi.json is
  // regenerated with them they are not checked; once it has them, they are.
  const awaitingContract = {'/v1/capture/templates', '/v1/capture/feedback'};
  bool awaiting(String path) =>
      awaitingContract.contains(path) && !paths.containsKey(path);

  test(
    'every operation the app calls exists in openapi.json (method + path)',
    () {
      final missing = [
        for (final e in ApiEndpoints.all)
          if (!awaiting(e.template) &&
              !(paths[e.template]?.containsKey(e.method.toLowerCase()) ??
                  false))
            '$e',
      ];
      expect(missing, isEmpty);
    },
  );

  test('no device registration: the app calls no /v1/devices route', () {
    expect(
      ApiEndpoints.all.where((e) => e.template.startsWith('/v1/devices')),
      isEmpty,
    );
  });

  test('every /v1 path literal in lib/ is a contract path', () {
    final literal = RegExp(r'''['"](/v1/[^'"?\s]*)''');
    final offenders = <String>[];
    for (final f in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.contains('/gen/')) continue;
      for (final m in literal.allMatches(f.readAsStringSync())) {
        final raw = m.group(1)!;
        // `$id` / `${x.id}` interpolations are path parameters.
        final p = norm(
          raw
              .replaceAll(RegExp(r'\$\{[^}]*\}'), '{}')
              .replaceAll(RegExp(r'\$[A-Za-z_]\w*'), '{}'),
        ).replaceAll(RegExp(r'/$'), '');
        if (!contract.containsKey(p) && !awaiting(p)) {
          offenders.add('${f.path}: $raw');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('query parameters the app sends are in the contract', () {
    Set<String> query(ApiEndpoint e) => {
      for (final p
          in (paths[e.template]![e.method.toLowerCase()]! as Map)['parameters']
                  as List? ??
              const [])
        if ((p as Map)['in'] == 'query') p['name'] as String,
    };
    expect(query(ApiEndpoints.syncPull), containsAll(['since', 'limit']));
    expect(query(ApiEndpoints.usernameAvailable), contains('u'));
  });

  test('TR-API-04 the error codes are those of schema ErrorCode', () {
    final codes = ((schemas['ErrorCode']!['enum']! as List).cast<String>())
        .toSet();
    expect(ApiErrorCode.all, codes);
    expect(props('ErrorResponseDto'), {'error'});
    expect(
      props('ErrorPayloadDto'),
      containsAll(['code', 'message', 'details']),
    );
  });

  test('users DTO field names match the contract', () {
    expect(props(MeDto.schema), containsAll(MeDto.readFields));
    final body = const UpdateMeDto(
      username: 'a',
      displayName: 'b',
      consentVersion: '1',
    ).toJson();
    expect(props(UpdateMeDto.schema), containsAll(body.keys));
    expect(
      props(UsernameAvailabilityDto.schema),
      containsAll(UsernameAvailabilityDto.readFields),
    );
  });

  test('profile photo DTO field names match the contract', () {
    final set = MeDto.setAvatar('avatars/u/a.jpg');
    expect(props(MeDto.setAvatarSchema), set.keys.toSet());
    expect(set.keys, containsAll(required(MeDto.setAvatarSchema)));
    expect(
      props(MeDto.avatarUploadRequestSchema),
      MeDto.avatarUploadRequest('image/jpeg', 1).keys.toSet(),
    );
    expect(
      props(MeDto.avatarUploadSchema),
      containsAll(MeDto.avatarUploadFields),
    );
    expect(MeDto.readFields, contains('avatarUrl'));
  });

  test('sync DTO field names match the contract', () {
    expect(props(SyncDto.changeSchema), SyncDto.changeFields.toSet());
    expect(props(SyncDto.resultSchema), containsAll(SyncDto.resultFields));
    expect(props(SyncDto.recordSchema), containsAll(SyncDto.recordFields));
    expect(props(SyncDto.errorSchema), containsAll(SyncDto.errorFields));
    expect(props(SyncDto.pullResponseSchema), SyncDto.pullFields.toSet());
    expect(props(SyncDto.pushResponseSchema), {'results'});
    final push = SyncDto.pushBody('device-1', const <OutboxEntry>[]);
    expect(props(SyncDto.pushSchema), push.keys.toSet());
    expect(push.keys, containsAll(required(SyncDto.pushSchema)));
  });

  test('entity wire data matches each *SyncDataDto (names and required)', () {
    const now = 1796011200000;
    void check(String schema, Map<String, Object?> data) {
      expect(props(schema), containsAll(data.keys), reason: schema);
      expect(data.keys, containsAll(required(schema)), reason: schema);
    }

    check(
      'PaymentSyncDataDto',
      SyncMappers.paymentToWire(paymentRow('p', now: now)),
    );
    check(
      'CategorySyncDataDto',
      SyncMappers.categoryToWire(
        const CategoryRow(
          id: 'c',
          name: 'n',
          type: 'spent',
          bucket: 'needs',
          countsAsIncome: false,
          colorHex: '#000000',
          isDefault: false,
          archived: false,
          sortOrder: 0,
          updatedAt: now,
          syncState: 'dirty',
        ),
      ),
    );
    check(
      'PlanTargetsSyncDataDto',
      SyncMappers.planTargetsToWire(
        const PlanTargetRow(
          id: 'plan',
          needsPct: 50,
          wantsPct: 30,
          savingsPct: 20,
          updatedAt: now,
          syncState: 'dirty',
        ),
      ),
    );
    check(
      'MyAccountSyncDataDto',
      SyncMappers.myAccountToWire(
        const MyAccountRow(
          id: 'a',
          counterpartyKey: 'k',
          label: 'K',
          updatedAt: now,
          syncState: 'dirty',
        ),
      ),
    );
    check(
      'CounterpartyOverrideSyncDataDto',
      SyncMappers.counterpartyOverrideToWire(
        const CounterpartyOverrideRow(
          counterpartyKey: 'k',
          counterpartyClass: 'person',
          updatedAt: now,
          syncState: 'dirty',
        ),
      ),
    );
  });

  test('the sync entity names are those of schema SyncEntity', () {
    final names = ((schemas['SyncEntity']!['enum']! as List).cast<String>())
        .toSet();
    expect(names, {
      'payment',
      'category',
      'plan_targets',
      'my_account',
      'counterparty_override',
    });
  });

  test('capture extract DTO field names match the contract (BR-AIX)', () {
    final body = ExtractDto.request([
      ExtractItem(
        id: 'w1',
        app: 'my.com.tngdigital.ewallet',
        title: 't',
        text: 'RM 0.10 received from TANING MARIO for [ME]',
        postedAt: DateTime.utc(2026, 12, 3),
        channel: 'transactions',
      ),
    ]);
    expect(props(ExtractDto.requestSchema), body.keys.toSet());
    final item = ((body['items']! as List).single as Map).keys.toSet();
    // ADR 0025: `channel` and the result's source/templateId arrive with the
    // regenerated openapi.json; checked once the contract has them.
    final itemProps = props(ExtractDto.itemSchema);
    expect(
      itemProps,
      containsAll(
        item.difference(
          itemProps.contains('channel') ? const <String>{} : {'channel'},
        ),
      ),
    );
    expect(item, containsAll(required(ExtractDto.itemSchema)));
    final resultProps = props(ExtractDto.resultSchema);
    expect(
      resultProps,
      resultProps.contains('templateId')
          ? {...ExtractDto.resultFields, ...ExtractDto.templateResultFields}
          : ExtractDto.resultFields,
    );
    expect(props(ExtractDto.responseSchema), containsAll(['results']));
  });

  test('template DTO field names match the contract (ADR 0025)', () {
    // Enabled by the regenerated openapi.json from the server branch.
    if (!schemas.containsKey(TemplatesDto.responseSchema)) {
      markTestSkipped('openapi.json has no ${TemplatesDto.responseSchema} yet');
      return;
    }
    expect(props(TemplatesDto.responseSchema), TemplatesDto.responseFields);
    expect(props(TemplatesDto.templateSchema), TemplatesDto.templateFields);
    expect(props(TemplatesDto.promoChannelSchema), {'app', 'channel'});
    final body = TemplatesDto.feedback(const [
      TemplateVote(templateId: 't', isPayment: true),
    ]);
    expect(props(TemplatesDto.feedbackSchema), body.keys.toSet());
    expect(props(TemplatesDto.feedbackItemSchema), {'templateId', 'isPayment'});
    final query = {
      for (final p
          in (paths[ApiEndpoints.captureTemplates.template]!['get']!
                      as Map)['parameters']
                  as List? ??
              const [])
        if ((p as Map)['in'] == 'query') p['name'] as String,
    };
    expect(query, contains('since'));
  });
}
