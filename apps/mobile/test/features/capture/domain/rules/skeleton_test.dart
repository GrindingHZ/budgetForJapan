import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/domain/rules/skeleton.dart';

/// ADR 0025: the Dart port gives the server's output for every shared vector
/// (the id hash is the server's alone).
void main() {
  final cases =
      ((jsonDecode(
                    File(
                      '../../packages/api-contract/fixtures/skeleton-vectors.json',
                    ).readAsStringSync(),
                  )
                  as Map)['cases']
              as List)
          .cast<Map<String, Object?>>();

  test('the shared vectors are there', () => expect(cases, isNotEmpty));

  for (final c in cases) {
    test(c['name']! as String, () {
      final title = c['title'] as String?;
      final text = c['text']! as String;
      final counterparty = c['counterparty'] as String?;
      final amountSen = c['amountSen'] as int?;
      final expected = c['expect']! as Map;

      final occurs =
          counterparty != null && counterpartyOccurs(title, text, counterparty);
      expect(occurs, expected['counterpartyOccurs']);
      final cp = occurs ? counterparty : null;
      final t = skeletonOf(title, cp);
      final b = skeletonOf(text, cp);
      expect((t, b), (expected['title'], expected['body']));
      final amountIndex = amountSen == null
          ? null
          : amountIndexOf(title, text, amountSen);
      expect(amountIndex, expected['amountIndex']);

      for (final r in (c['reads']! as List).cast<Map<String, Object?>>()) {
        final e = r['expect'] as Map?;
        expect(
          matchTemplate(
            title: t,
            body: b,
            amountIndex: amountIndex,
            notificationTitle: r['title'] as String?,
            text: r['text']! as String,
          ),
          e == null
              ? isNull
              : SkeletonMatch(
                  counterparty: e['counterparty'] as String?,
                  amountSen: e['amountSen'] as int?,
                ),
          reason: r['text'] as String,
        );
      }
    });
  }

  test('amountSenOf reads commas and one decimal', () {
    expect(amountSenOf('RM1,234.5'), 123450);
    expect(amountSenOf('MYR 5'), 500);
    expect(amountSenOf('none'), isNull);
  });
}
