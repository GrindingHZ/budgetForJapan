import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/env.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/ui/ui.dart';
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
    final wasOn = await ref.read(developerOptionsProvider.future);
    if (!wasOn) await ref.read(developerOptionsProvider.notifier).set(true);
    if (!mounted) return;
    showToast(
      context,
      wasOn ? l.developerOptionsAlreadyOn : l.developerOptionsOn,
      icon: PhosphorIconsFill.code,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final version = ref.watch(_versionProvider).value ?? '…';
    final lastSync = switch (ref.watch(lastSuccessfulSyncProvider)) {
      null => l.syncNever,
      final t => DateLabels.dayTime(
        t.millisecondsSinceEpoch,
        now: ref.watch(clockProvider).now(),
      ),
    };
    return Scaffold(
      appBar: AppTopBar(title: l.settingsAbout),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s32,
              AppSpace.gutter,
              AppSpace.s24,
            ),
            child: Column(
              children: [
                const BoLuiLogo(height: 36),
                const SizedBox(height: AppSpace.s12),
                Text(
                  l.tagline,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: c.fgMuted),
                ),
              ],
            ),
          ),
          ListCell(
            key: const Key('about-version'),
            media: const IconCircle(PhosphorIconsRegular.info),
            title: l.aboutVersion,
            value: version,
            onTap: _tapVersion,
          ),
          ListCell(
            key: const Key('about-api'),
            media: const IconCircle(PhosphorIconsRegular.globeSimple),
            title: l.aboutServer,
            description: Env.apiHost.isEmpty ? '—' : Env.apiHost,
            value: Env.envName,
          ),
          // TR-NET-11: the last successful sync, in all builds.
          ListCell(
            key: const Key('about-last-sync'),
            media: const IconCircle(PhosphorIconsRegular.cloudCheck),
            title: l.syncLastSuccess,
            value: lastSync,
          ),
          ListCell.navigation(
            key: const Key('about-licences'),
            media: const IconCircle(PhosphorIconsRegular.fileText),
            title: l.settingsLicences,
            onTap: () =>
                showLicensePage(context: context, applicationName: l.appTitle),
          ),
        ],
      ),
    );
  }
}
