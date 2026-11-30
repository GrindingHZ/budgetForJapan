import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/network/api_paths.dart';
import 'package:bolui/dev/dev_insights.dart';
import 'package:bolui/features/insights/data/datasources/remote/insights_remote.dart';
import 'package:bolui/features/insights/data/models/insight_dto.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';
import 'package:bolui/features/notifications/data/datasources/remote/notification_settings_remote.dart';
import 'package:bolui/features/notifications/data/models/notification_settings_dto.dart';
import 'package:bolui/features/notifications/domain/entities/notification_settings.dart';

import '../../support/http_spy.dart';

/// ADR 0004: insights and notification settings against openapi.json.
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
      ApiEndpoints.devGenerateInsight,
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
  });

  test('insight DTO fields match the contract', () {
    expect(props(InsightDto.listSchema), InsightDto.listFields.toSet());
    expect(props(InsightDto.listItemSchema), InsightDto.listItemFields.toSet());
    expect(props(InsightDto.insightSchema), InsightDto.insightFields.toSet());
    expect(props(InsightDto.factSchema), InsightDto.factFields.toSet());
    expect(
      props(InsightDto.generateSchema),
      containsAll(InsightDto.generateFields),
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

  test('dev generate posts to the dev route', () async {
    final spy = HttpSpy(
      respond: (_) async => {
        'month': '2026-10',
        'users': 1,
        'skipped': 0,
        'written': 1,
        'ai': 1,
        'template': 0,
        'failed': 0,
      },
    );
    final r = await generateInsightNow(spy.dio(), '2026-10');
    expect(spy.requests.single.method, 'POST');
    expect(spy.requests.single.path, '/v1/dev/insights/2026-10/generate');
    expect(r.written, 1);
  });

  test('notification settings: GET and a PATCH with only the change', () async {
    final spy = HttpSpy(
      respond: (_) async => {
        for (final f in NotificationSettingsDto.fields) f: true,
        'reaction': false,
      },
    );
    final remote = NotificationSettingsRemote(spy.dio());
    expect((await remote.get()).isOn(PushEvent.reaction), isFalse);
    await remote.update({PushEvent.reaction: false});
    expect(spy.requests.last.method, 'PATCH');
    expect(spy.requests.last.path, '/v1/me/notification-settings');
    expect(spy.requests.last.body, {'reaction': false});
  });
}
