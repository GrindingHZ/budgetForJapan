import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/env.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';

final _versionProvider = FutureProvider.autoDispose<String>((ref) async {
  try {
    return await ref.watch(deviceControlProvider).versionName();
  } catch (_) {
    return '—';
  }
});

/// Settings → About (TR-NET-11): the API host and app version in all builds.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final version = ref.watch(_versionProvider).value ?? '…';
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsAbout)),
      body: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.appTitle, style: BoLuiType.title),
            Text(l.tagline),
            const SizedBox(height: BoLuiSpace.m),
            Text(
              l.aboutBody(Env.apiHost.isEmpty ? '—' : Env.apiHost, version),
              key: const Key('about-body'),
            ),
            Text(Env.envName),
            // TR-NET-11: the last successful sync, in all builds.
            Text(
              l.aboutLastSync(switch (ref.watch(lastSuccessfulSyncProvider)) {
                null => l.syncNever,
                final t => DateLabels.dayTime(
                  t.millisecondsSinceEpoch,
                  now: ref.watch(clockProvider).now(),
                ),
              }),
              key: const Key('about-last-sync'),
            ),
          ],
        ),
      ),
    );
  }
}
