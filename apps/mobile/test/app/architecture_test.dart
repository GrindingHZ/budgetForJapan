import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

List<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

void main() {
  test(
    'TR-ARC-01 domain files import no Flutter, drift, dio or platform library',
    () {
      final bad = RegExp(
        r'''(import|export)\s+['"](package:flutter|package:drift|package:dio|package:shared_preferences|dart:io|dart:ui|dart:html)''',
      );
      final files = _dartFiles(
        'lib/features',
      ).where((f) => f.path.contains('/domain/')).toList();
      final offenders = [
        for (final f in files)
          if (bad.hasMatch(f.readAsStringSync())) f.path,
      ];
      expect(files, isNotEmpty);
      expect(offenders, isEmpty);
    },
  );

  test(
    'TR-ARC-04 a feature imports another feature only through its domain',
    () {
      final import = RegExp(r'''import\s+['"]([^'"]+)['"]''');
      final offenders = <String>[];
      for (final f in _dartFiles('lib/features')) {
        final own = f.path.split('lib/features/')[1].split('/').first;
        for (final m in import.allMatches(f.readAsStringSync())) {
          var target = m.group(1)!;
          if (target.startsWith('package:bolui/')) {
            target = 'lib/${target.substring('package:bolui/'.length)}';
          } else if (!target.contains(':')) {
            target = p.normalize(p.join(p.dirname(f.path), target));
          } else {
            continue;
          }
          final hit = RegExp(
            r'lib/features/([a-z_]+)/(data|presentation)/',
          ).firstMatch(target);
          if (hit != null && hit.group(1) != own) {
            offenders.add('${f.path} -> $target');
          }
        }
      }
      expect(offenders, isEmpty);
    },
  );

  test('TR-ARC-02 drift rows stay in data/ and core/', () {
    final drift = RegExp(
      r'''import\s+['"][^'"]*core/database/app_database\.dart['"]''',
    );
    final offenders = [
      for (final f in _dartFiles('lib/features'))
        if ((f.path.contains('/domain/') ||
                f.path.contains('/presentation/')) &&
            drift.hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('TR-PH-02 domain rules hold no TODO', () {
    final todo = [
      for (final f in _dartFiles('lib/features'))
        if (f.path.contains('/domain/rules/') &&
            f.readAsStringSync().contains('TODO'))
          f.path,
    ];
    expect(todo, isEmpty);
  });

  test('TR-NET-01 no URL is hard-coded outside core/config/env.dart', () {
    final url = RegExp(r'''['"]https?://''');
    final offenders = [
      for (final f in _dartFiles('lib'))
        if (!f.path.endsWith('core/config/env.dart') &&
            !f.path.contains('/gen/') &&
            url.hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(offenders, isEmpty);
  });
}
