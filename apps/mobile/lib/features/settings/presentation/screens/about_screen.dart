import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/env.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../providers/developer_options_provider.dart';

final _versionProvider = FutureProvider.autoDispose<String>((ref) async {
  try {
    return await ref.watch(deviceControlProvider).versionName();
  } catch (_) {
    return '—';
  }
});

/// Settings → About (TR-NET-11): the API host and app version in all builds.
/// Tapping the version 7 times turns on Developer options.
class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  static const developerTaps = 7;

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  int _taps = 0;

  Future<void> _tapVersion() async {
    if (++_taps < AboutScreen.developerTaps) return;
    _taps = 0;
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final wasOn = await ref.read(developerOptionsProvider.future);
    if (!wasOn) await ref.read(developerOptionsProvider.notifier).set(true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasOn ? l.developerOptionsAlreadyOn : l.developerOptionsOn,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final version = ref.watch(_versionProvider).value ?? '…';
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsAbout)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.s,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.appTitle, style: BoLuiType.title),
                Text(l.tagline),
              ],
            ),
          ),
          ListTile(
            key: const Key('about-version'),
            title: Text(l.aboutVersion),
            subtitle: Text(version),
            onTap: _tapVersion,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.aboutApi(Env.apiHost.isEmpty ? '—' : Env.apiHost),
                  key: const Key('about-api'),
                ),
                Text(Env.envName),
                // TR-NET-11: the last successful sync, in all builds.
                Text(
                  l.aboutLastSync(switch (ref.watch(
                    lastSuccessfulSyncProvider,
                  )) {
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
        ],
      ),
    );
  }
}
