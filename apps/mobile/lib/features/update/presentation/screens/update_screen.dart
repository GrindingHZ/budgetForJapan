import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/update_state.dart';
import '../providers/update_providers.dart';
import '../../../../core/widgets/page_parts.dart';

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
    final c = context.colors;
    final repo = ref.watch(updateRepositoryProvider);
    final state = ref.watch(updateStateProvider);
    final upgrade = ref.watch(upgradeRequiredProvider);
    final installed = ref.watch(installedVersionProvider).value;
    final lastCheck = ref.watch(updateLastCheckProvider).value;

    Widget checkButton({bool busy = false}) => PrimaryButton(
      key: const Key('update-check'),
      label: l.updateCheckNow,
      loading: busy,
      onPressed: repo.enabled && !busy ? () => repo.check(manual: true) : null,
    );

    final (String status, StatusTone tone, Key? statusKey) = switch (state) {
      _ when !repo.enabled => (
        l.updateStatusNoSource,
        StatusTone.neutral,
        null,
      ),
      UpdateIdle() => (l.updateStatusNotChecked, StatusTone.neutral, null),
      UpdateChecking() => (
        l.updateChecking,
        StatusTone.neutral,
        const Key('update-checking'),
      ),
      UpdateUpToDate() => (
        l.updateStatusUpToDate,
        StatusTone.positive,
        const Key('update-up-to-date'),
      ),
      UpdateAvailable() ||
      UpdateDownloading() ||
      UpdateInstalling() => (l.updateAvailableTitle, StatusTone.primary, null),
      UpdateFailed() => (l.updateStatusFailed, StatusTone.negative, null),
    };
    Widget hero(Widget media, String title, {Key? key, String? body}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        media,
        const SizedBox(height: AppSpace.s16),
        Text(
          title,
          key: key,
          style: AppText.title3.copyWith(color: c.fg),
        ),
        if (body != null) ...[
          const SizedBox(height: AppSpace.s4),
          Text(body, style: AppText.body.copyWith(color: c.fgMuted)),
        ],
      ],
    );

    final (List<Widget> content, List<Widget> actions) = switch (state) {
      _ when !repo.enabled => (
        [
          Text(
            l.updateNotConfigured,
            key: const Key('update-not-configured'),
            style: AppText.body.copyWith(color: c.fgMuted),
          ),
        ],
        [checkButton()],
      ),
      UpdateIdle() => (const <Widget>[], [checkButton()]),
      UpdateChecking() => (const <Widget>[], [checkButton(busy: true)]),
      UpdateUpToDate() => (
        [
          Text(
            l.updateUpToDate,
            style: AppText.body.copyWith(color: c.fgMuted),
          ),
        ],
        [checkButton()],
      ),
      UpdateAvailable(:final update) ||
      UpdateDownloading(:final update) ||
      UpdateInstalling(:final update) => (
        [
          hero(
            const IconCircle.primary(
              PhosphorIconsRegular.downloadSimple,
              size: 56,
            ),
            l.updateAvailableTitle,
            key: const Key('update-available'),
            body: l.updateAvailableBody(update.versionName),
          ),
          if (update.notes.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpace.s24),
            Text(
              l.updateWhatsNew,
              style: AppText.headline.copyWith(color: c.fg),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              update.notes,
              key: const Key('update-notes'),
              style: AppText.body.copyWith(color: c.fgMuted),
            ),
          ],
        ],
        switch (state) {
          UpdateDownloading(:final progress) => [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpace.s2),
              child: LinearProgressIndicator(
                key: const Key('update-progress'),
                value: progress,
                minHeight: AppSpace.s4,
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              progress == null
                  ? l.updateDownloading
                  : l.updateDownloadingPct((progress * 100).round()),
              textAlign: TextAlign.center,
              style: AppText.money(AppText.label2).copyWith(color: c.fgMuted),
            ),
          ],
          UpdateInstalling() => [
            Text(
              l.updateInstalling,
              key: const Key('update-installing'),
              textAlign: TextAlign.center,
              style: AppText.label2.copyWith(color: c.fgMuted),
            ),
            const SizedBox(height: AppSpace.s8),
            TertiaryButton(label: l.close, expand: true, onPressed: repo.later),
          ],
          _ => [
            PrimaryButton(
              key: const Key('update-download'),
              icon: PhosphorIconsBold.downloadSimple,
              label: l.updateDownload,
              onPressed: repo.downloadAndInstall,
            ),
            const SizedBox(height: AppSpace.s4),
            TertiaryButton(
              label: l.updateLater,
              expand: true,
              onPressed: repo.later,
            ),
          ],
        },
      ),
      UpdateFailed(:final error, :final retry) => (
        [
          hero(
            IconCircle.category(
              PhosphorIconsRegular.warningCircle,
              tint: c.fgNegative,
              size: 56,
            ),
            updateErrorText(l, error),
            key: Key('update-failed-${error.name}'),
          ),
        ],
        [
          SecondaryButton(
            key: const Key('update-retry'),
            label: l.updateTryAgain,
            onPressed: () {
              repo.later();
              if (retry == null) repo.check(manual: true);
            },
          ),
        ],
      ),
    };

    return Scaffold(
      appBar: const AppTopBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpace.s24),
                children: [
                  LargeTitle(l.settingsUpdates),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.gutter,
                    ),
                    child: _VersionCard(
                      version: installed == null
                          ? null
                          : l.updateInstalled(installed.$1, '${installed.$2}'),
                      status: StatusPill(
                        key: statusKey,
                        label: status,
                        tone: tone,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  ListCell(
                    key: const Key('update-last-check'),
                    media: const IconCircle(PhosphorIconsRegular.clock),
                    title: l.updateLastChecked,
                    value: lastCheck == null
                        ? null
                        : lastCheck == 0
                        ? l.updateNever
                        : DateLabels.dayTime(
                            lastCheck,
                            now: ref.watch(clockProvider).now(),
                          ),
                  ),
                  if (upgrade)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.gutter,
                        AppSpace.s16,
                        AppSpace.gutter,
                        0,
                      ),
                      child: Container(
                        key: const Key('update-required'),
                        padding: const EdgeInsets.all(AppSpace.s16),
                        decoration: BoxDecoration(
                          color: c.bgNegativeWash,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              PhosphorIconsRegular.warningCircle,
                              color: c.fgNegative,
                              size: AppSize.iconM - 4,
                            ),
                            const SizedBox(width: AppSpace.s12),
                            Expanded(
                              child: Text(
                                l.updateRequiredNote,
                                style: AppText.label1.copyWith(
                                  color: c.fgNegative,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpace.s16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.gutter,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: content,
                    ),
                  ),
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  AppSpace.s8,
                  AppSpace.gutter,
                  AppSpace.s16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The installed app: its mark, name, version and where updates stand.
class _VersionCard extends StatelessWidget {
  const _VersionCard({required this.version, required this.status});

  final String? version;
  final Widget status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return AppCard(
      style: AppCardStyle.filled,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.bgPrimary,
              borderRadius: BorderRadius.circular(AppRadius.r12),
            ),
            child: BoLuiMark(size: 28, color: c.fgOnPrimary),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.appTitle, style: AppText.headline.copyWith(color: c.fg)),
                if (version != null)
                  Text(
                    version!,
                    key: const Key('update-installed'),
                    style: AppText.money(
                      AppText.label2,
                    ).copyWith(color: c.fgMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Flexible(child: status),
        ],
      ),
    );
  }
}
