import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/entities/update_state.dart';
import '../providers/update_providers.dart';

/// The text for an [UpdateError].
String updateErrorText(AppLocalizations l, UpdateError e) => switch (e) {
  UpdateError.checkFailed => l.updateCheckFailed,
  UpdateError.needsPermission => l.updateAllowInstall,
  UpdateError.downloadFailed => l.updateInstallFailed,
  UpdateError.checksumMismatch => l.updateChecksumFailed,
  UpdateError.wrongApk => l.updateWrongApk,
  UpdateError.installFailed => l.updateInstallFailed,
};

/// Settings → Check for updates (TR-UPD-01): the installed version, a manual
/// check, the offered version with its notes, Download with progress. The
/// 426 banner (TR-NET-08, TC-NET-04) and the Home banner open this screen.
class UpdateScreen extends ConsumerStatefulWidget {
  const UpdateScreen({super.key});

  @override
  ConsumerState<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends ConsumerState<UpdateScreen> {
  @override
  void initState() {
    super.initState();
    // Opening the screen is a manual check, unless an update is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(updateStateProvider);
      if (s is UpdateIdle || s is UpdateUpToDate) {
        ref.read(updateRepositoryProvider).check(manual: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final repo = ref.watch(updateRepositoryProvider);
    final state = ref.watch(updateStateProvider);
    final upgrade = ref.watch(upgradeRequiredProvider);
    final installed = ref.watch(installedVersionProvider).value;

    Widget checkButton() => OutlinedButton(
      key: const Key('update-check'),
      onPressed: () => repo.check(manual: true),
      child: Text(l.updateCheckNow),
    );

    final List<Widget> content = switch (state) {
      _ when !repo.enabled => [
        Text(
          l.updateNotConfigured,
          key: const Key('update-not-configured'),
          style: BoLuiType.body.copyWith(color: c.muted),
        ),
      ],
      UpdateIdle() => [checkButton()],
      UpdateChecking() => [
        const LinearProgressIndicator(),
        const SizedBox(height: BoLuiSpace.s),
        Text(l.updateChecking, key: const Key('update-checking')),
      ],
      UpdateUpToDate() => [
        Text(
          l.updateUpToDate,
          key: const Key('update-up-to-date'),
          style: BoLuiType.body,
        ),
        const SizedBox(height: BoLuiSpace.m),
        checkButton(),
      ],
      UpdateAvailable(:final update) ||
      UpdateDownloading(:final update) ||
      UpdateInstalling(:final update) => [
        Text(
          l.updateAvailableTitle,
          key: const Key('update-available'),
          style: BoLuiType.title,
        ),
        const SizedBox(height: BoLuiSpace.xs),
        Text(l.updateAvailableBody(update.versionName), style: BoLuiType.body),
        if (update.notes.trim().isNotEmpty) ...[
          const SizedBox(height: BoLuiSpace.m),
          Text(l.updateWhatsNew, style: BoLuiType.label),
          const SizedBox(height: BoLuiSpace.xs),
          Text(
            update.notes,
            key: const Key('update-notes'),
            style: BoLuiType.body.copyWith(color: c.muted),
          ),
        ],
        const SizedBox(height: BoLuiSpace.l),
        ...switch (state) {
          UpdateDownloading(:final progress) => [
            LinearProgressIndicator(
              key: const Key('update-progress'),
              value: progress,
            ),
            const SizedBox(height: BoLuiSpace.s),
            Text(
              progress == null
                  ? l.updateDownloading
                  : l.updateDownloadingPct((progress * 100).round()),
            ),
          ],
          UpdateInstalling() => [
            Text(l.updateInstalling, key: const Key('update-installing')),
            const SizedBox(height: BoLuiSpace.s),
            TextButton(onPressed: repo.later, child: Text(l.close)),
          ],
          _ => [
            FilledButton.icon(
              key: const Key('update-download'),
              onPressed: repo.downloadAndInstall,
              icon: const Icon(Icons.download),
              label: Text(l.updateDownload),
            ),
            TextButton(onPressed: repo.later, child: Text(l.updateLater)),
          ],
        },
      ],
      UpdateFailed(:final error, :final retry) => [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: c.danger),
            const SizedBox(width: BoLuiSpace.s),
            Expanded(
              child: Text(
                updateErrorText(l, error),
                key: Key('update-failed-${error.name}'),
                style: BoLuiType.body,
              ),
            ),
          ],
        ),
        const SizedBox(height: BoLuiSpace.m),
        OutlinedButton(
          key: const Key('update-retry'),
          onPressed: () {
            repo.later();
            if (retry == null) repo.check(manual: true);
          },
          child: Text(l.updateTryAgain),
        ),
      ],
    };

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsUpdates)),
      body: ListView(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        children: [
          if (upgrade) ...[
            Container(
              key: const Key('update-required'),
              padding: const EdgeInsets.all(BoLuiSpace.s + 4),
              decoration: BoxDecoration(
                color: c.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
              ),
              child: Text(
                l.updateRequiredNote,
                style: BoLuiType.label.copyWith(color: c.danger),
              ),
            ),
            const SizedBox(height: BoLuiSpace.m),
          ],
          if (installed != null)
            Text(
              l.updateInstalled(installed.$1, '${installed.$2}'),
              key: const Key('update-installed'),
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
          const SizedBox(height: BoLuiSpace.m),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: content,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
