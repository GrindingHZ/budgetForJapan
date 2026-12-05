import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/network/api_paths.dart';
import 'package:bolui/features/insights/data/datasources/remote/insights_remote.dart';
import 'package:bolui/features/insights/data/models/insight_dto.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';
import 'package:bolui/features/notifications/data/datasources/remote/notification_settings_remote.dart';
import 'package:bolui/features/notifications/data/datasources/remote/notifications_remote.dart';
import 'package:bolui/features/notifications/data/models/app_notification_dto.dart';
import 'package:bolui/features/notifications/data/models/notification_settings_dto.dart';
import 'package:bolui/features/notifications/domain/entities/notification_settings.dart';

import '../../support/http_spy.dart';

/// ADR 0004: insights and notifications against openapi.json.
void main() {
  final spec =
      jsonDecode(
            File('../../packages/api-contract/openapi.json').readAsStringSync(),
          )
          as Map<String, Object?>;
  final paths = (spec['paths']! as Map).cast<String, Map<String, Object?>>();
  final schemas = ((spec['components']! as Map)['schemas']! as Map)
      .cast<String, Map<String, Object?>>();
  Set<String> props(String s) =>
      ((schemas[s]!['properties'] as Map?) ?? const {}).keys
          .cast<String>()
          .toSet();
  Set<String> required(String s) =>
      ((schemas[s]!['required'] as List?) ?? const []).cast<String>().toSet();

  test('the endpoints exist with their method', () {
    for (final e in [
      ApiEndpoints.listInsights,
      ApiEndpoints.getInsight,
      ApiEndpoints.generateInsight,
      ApiEndpoints.listNotifications,
      ApiEndpoints.getNotificationSettings,
      ApiEndpoints.updateNotificationSettings,
    ]) {
      expect(
        paths[e.template]?.containsKey(e.method.toLowerCase()),
        isTrue,
        reason: '$e',
      );
      expect(ApiEndpoints.all, contains(e));
    }
    final query = {
      for (final p
          in (paths['/v1/insights']!['get']! as Map)['parameters'] as List)
        if ((p as Map)['in'] == 'query') p['name'],
    };
    expect(query, containsAll(['cursor', 'limit']));
    final notifQuery = {
      for (final p
          in (paths['/v1/me/notifications']!['get']! as Map)['parameters']
              as List)
        if ((p as Map)['in'] == 'query') p['name'],
    };
    expect(notifQuery, containsAll(['after', 'limit']));
  });

  test('notification DTO fields match the contract', () {
    expect(
      props(AppNotificationDto.listSchema),
      AppNotificationDto.listFields.toSet(),
    );
    expect(
      props(AppNotificationDto.itemSchema),
      AppNotificationDto.itemFields.toSet(),
    );
    expect(
      props(AppNotificationDto.targetSchema),
      AppNotificationDto.targetFields.toSet(),
    );
    final targets = (schemas['NotificationTargetType']!['enum']! as List)
        .cast<String>();
    expect(targets.toSet(), {'post', 'group', 'friends', 'insight'});
  });

  test(
    'the notifications remote sends after and limit and reads a page',
    () async {
      final spy = HttpSpy(
        respond: (_) async => {
          'items': [
            {
              'id': 'n1',
              'type': 'friend_request_received',
              'title': 'BoLui',
              'body': 'Mei Ling wants to be friends',
              'target': {'type': 'friends', 'id': 'r1'},
              'createdAt': '2026-11-30T04:00:00.000Z',
            },
            {
              'id': 'n2',
              'type': 'insight_ready',
              'title': 'BoLui',
              'body': 'Your October summary is ready',
              'target': null,
              'createdAt': '2026-11-30T05:00:00.000Z',
            },
          ],
          'nextCursor': 'c2',
        },
      );
      final page = await NotificationsRemote(
        spy.dio(),
      ).list(after: 'c1', limit: 50);
      expect(spy.requests.single.path, '/v1/me/notifications');
      expect(spy.requests.single.query, {'after': 'c1', 'limit': 50});
      expect(page.nextCursor, 'c2');
      expect(page.items.first.target!.type, 'friends');
      expect(page.items.first.target!.id, 'r1');
      expect(page.items.first.title, 'BoLui');
      expect(page.items.last.target, isNull);
      expect(page.items.last.createdAt, DateTime.utc(2026, 11, 30, 5));
    },
  );

  test('insight DTO fields match the contract', () {
    expect(props(InsightDto.listSchema), InsightDto.listFields.toSet());
    expect(props(InsightDto.listItemSchema), InsightDto.listItemFields.toSet());
    expect(props(InsightDto.insightSchema), InsightDto.insightFields.toSet());
    expect(props(InsightDto.factSchema), InsightDto.factFields.toSet());
    expect(
      props(InsightDto.generatedSchema),
      InsightDto.generatedFields.toSet(),
    );
    final generate =
        (paths['/v1/insights/{month}/generate']!['post']! as Map)['responses']
            as Map;
    expect(
      (((generate['200'] as Map)['content'] as Map)['application/json']
          as Map)['schema'],
      {r'$ref': '#/components/schemas/${InsightDto.generatedSchema}'},
    );
    expect(
      InsightDto.insightFields.toSet(),
      containsAll(required(InsightDto.insightSchema)),
    );
    final source = (schemas['InsightSummarySource']!['enum']! as List)
        .cast<String>();
    expect(source.toSet(), {for (final s in SummarySource.values) s.name});
  });

  test('notification settings DTO fields match the contract', () {
    expect(
      props(NotificationSettingsDto.schema),
      NotificationSettingsDto.fields.toSet(),
    );
    expect(
      props(NotificationSettingsDto.updateSchema),
      NotificationSettingsDto.fields.toSet(),
    );
  });

  test('the remote reads list and month; facts in priority order', () async {
    final spy = HttpSpy(
      respond: (r) async => r.path == '/v1/insights'
          ? {
              'items': [
                {
                  'month': '2026-10',
                  'monthLabel': 'October 2026',
                  'summarySource': 'template',
                  'writtenAt': '2026-10-31T16:30:00.000Z',
                },
              ],
              'nextCursor': 'abc',
            }
          : {
              'month': '2026-10',
              'monthLabel': 'October 2026',
              'summary': 'S',
              'summarySource': 'ai',
              'writtenAt': '2026-10-31T16:30:00.000Z',
              'changedSinceWritten': true,
              'facts': [
                {
                  'id': 'F03',
                  'priority': 2,
                  'text': 'b',
                  'display': ['x'],
                },
                {'id': 'F01', 'priority': 1, 'text': 'a', 'display': []},
              ],
            },
    );
    final remote = InsightsRemote(spy.dio());
    final page = await remote.list(cursor: 'c0');
    expect(page.items.single.summarySource, SummarySource.template);
    expect(page.items.single.writtenAt, DateTime.utc(2026, 10, 31, 16, 30));
    expect(page.nextCursor, 'abc');
    final i = await remote.month('2026-10');
    expect(spy.requests.last.path, '/v1/insights/2026-10');
    expect(i.changedSinceWritten, isTrue);
    expect(i.facts.map((f) => f.id), ['F01', 'F03']);
    expect(i.facts.last.display, ['x']);
  });

  test('generate POSTs the month and reads what was written', () async {
    final spy = HttpSpy(
      respond: (_) async => {
        'month': '2026-10',
        'users': 1,
        'skipped': 0,
        'written': 1,
        'ai': 0,
        'template': 1,
        'failed': 0,
      },
    );
    final g = await InsightsRemote(spy.dio()).generate('2026-10');
    expect(spy.requests.single.method, 'POST');
    expect(spy.requests.single.path, '/v1/insights/2026-10/generate');
    expect(g.month, '2026-10');
    expect(g.written, isTrue);
    expect(g.template, isTrue);
  });

  test('notification settings: GET and a PATCH with only the change', () async {
    final spy = HttpSpy(
      respond: (_) async => {
        for (final f in NotificationSettingsDto.fields) f: true,
        'reaction': false,
      },
    );
    final remote = NotificationSettingsRemote(spy.dio());
    expect((await remote.get()).isOn(NotificationEvent.reaction), isFalse);
    await remote.update({NotificationEvent.reaction: false});
    expect(spy.requests.last.method, 'PATCH');
    expect(spy.requests.last.path, '/v1/me/notification-settings');
    expect(spy.requests.last.body, {'reaction': false});
  });
}
