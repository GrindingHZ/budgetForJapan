import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/sync_models.dart';
import '../../../../core/widgets/page_parts.dart';

String syncTimeText(BuildContext context, DateTime? t, DateTime now) =>
    t == null
    ? context.l10n.syncNever
    : DateLabels.dayTime(t.millisecondsSinceEpoch, now: now);

/// Settings → Sync status: last upload/download, pending count, issues.
class SyncStatusScreen extends ConsumerWidget {
  const SyncStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final status = ref.watch(syncStatusProvider).value ?? SyncStatus.empty;
    final run =
        ref.watch(syncRunStateProvider).value ??
        ref.read(syncSchedulerProvider).state;
    final upgrade = ref.watch(upgradeRequiredProvider);
    final skew = ref.watch(clockSkewProvider);
    final now = ref.watch(clockProvider).now();
    final stateText = switch (run.phase) {
      SyncPhase.running => l.syncRunning,
      SyncPhase.waitingToRetry => l.syncRetryAt(
        run.nextRetryAt == null
            ? '…'
            : DateLabels.dayTime(
                run.nextRetryAt!.millisecondsSinceEpoch,
                now: now,
              ),
      ),
      SyncPhase.blocked ||
      SyncPhase.failed => l.syncFailed(run.lastErrorCode ?? '?'),
      SyncPhase.idle => l.syncUpToDate,
    };
    final (IconData stateIcon, Color stateTint) = switch (run.phase) {
      SyncPhase.idle => (PhosphorIconsRegular.cloudCheck, c.fgPositive),
      SyncPhase.running => (PhosphorIconsRegular.arrowsClockwise, c.fgPrimary),
      SyncPhase.waitingToRetry => (PhosphorIconsRegular.clock, c.fgWarning),
      SyncPhase.blocked ||
      SyncPhase.failed => (PhosphorIconsRegular.warningCircle, c.fgNegative),
    };
    Widget time(String title, DateTime? t) =>
        ListCell(title: title, value: syncTimeText(context, t, now));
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
                  LargeTitle(l.settingsSync),
                  const SizedBox(height: AppSpace.s8),
                  if (upgrade)
                    ListCell.navigation(
                      key: const Key('sync-upgrade'),
                      media: IconCircle.category(
                        PhosphorIconsRegular.downloadSimple,
                        tint: c.fgNegative,
                      ),
                      title: l.updateRequiredBanner,
                      onTap: () => context.pushOnce(Routes.updates),
                    ),
                  if (skew)
                    ListCell(
                      key: const Key('sync-clock-skew'),
                      media: IconCircle.category(
                        PhosphorIconsRegular.clock,
                        tint: c.fgWarning,
                      ),
                      title: l.clockSkewBanner,
                    ),
                  if (!online)
                    ListCell.navigation(
                      key: const Key('sync-signed-out'),
                      media: const IconCircle(PhosphorIconsRegular.signIn),
                      title: l.syncSignedOut,
                      onTap: () => context.pushOnce(Routes.signIn),
                    )
                  else
                    ListCell(
                      key: const Key('sync-state'),
                      media: IconCircle.category(stateIcon, tint: stateTint),
                      title: stateText,
                    ),
                  ListCell(
                    media: const IconCircle(PhosphorIconsRegular.cloudArrowUp),
                    title: l.syncPending,
                    end: Text(
                      '${status.pending}',
                      key: const Key('sync-pending'),
                      style: AppText.money(
                        AppText.headline,
                      ).copyWith(color: c.fg),
                    ),
                  ),
                  ListCell(
                    key: const Key('sync-issues'),
                    media: status.issues > 0
                        ? IconCircle.category(
                            PhosphorIconsRegular.warningCircle,
                            tint: c.fgNegative,
                          )
                        : const IconCircle(PhosphorIconsRegular.warningCircle),
                    title: l.syncIssues,
                    value: '${status.issues}',
                    valueColor: status.issues > 0 ? c.fgNegative : null,
                    chevron: true,
                    onTap: () => context.pushOnce(Routes.syncIssues),
                  ),
                  SectionHeader(title: l.syncHistorySection),
                  time(l.syncLastPush, status.lastPushAt),
                  time(l.syncLastPull, status.lastPullAt),
                  time(l.syncLastSuccess, status.lastSuccessAt),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.gutter,
                AppSpace.s16,
              ),
              child: PrimaryButton(
                key: const Key('sync-now'),
                label: l.syncNow,
                loading: online && run.phase == SyncPhase.running,
                onPressed: online && run.phase != SyncPhase.running
                    ? () => ref.read(syncSchedulerProvider).requestNow()
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Settings → Sync issues: rejected changes with Retry / Discard (TR-SYN-02).
class SyncIssuesScreen extends ConsumerWidget {
  const SyncIssuesScreen({super.key});

  static String entityName(AppLocalizations l, String entity) =>
      switch (entity) {
        'payment' => l.syncEntityPayment,
        'category' => l.syncEntityCategory,
        'plan_targets' => l.syncEntityPlanTargets,
        'my_account' => l.syncEntityMyAccount,
        'counterparty_override' => l.syncEntityOverride,
        _ => entity,
      };

  static String errorText(AppLocalizations l, String code) => switch (code) {
    ApiErrorCode.validationFailed => l.syncErrorValidation,
    ApiErrorCode.idConflict => l.syncErrorIdConflict,
    _ => l.syncErrorOther(code),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final issues = ref.watch(syncIssuesProvider).value ?? const <SyncIssue>[];
    final store = ref.read(syncStoreProvider);
    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          LargeTitle(l.syncIssues),
          if (issues.isEmpty)
            EmptyState(
              illustration: BoLuiIllustration.allCaughtUp,
              title: l.syncIssuesEmptyTitle,
              body: l.syncIssuesEmptyBody,
            ),
          for (final x in issues)
            Padding(
              key: Key('sync-issue-${x.seq}'),
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s12,
                AppSpace.s8,
                AppSpace.s12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconCircle.category(
                    PhosphorIconsRegular.warningCircle,
                    tint: c.fgNegative,
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entityName(l, x.entity),
                          style: AppText.headline.copyWith(color: c.fg),
                        ),
                        Text(
                          [
                            errorText(l, x.errorCode),
                            if (x.errorMessage.isNotEmpty) x.errorMessage,
                          ].join('\n'),
                          style: AppText.label2.copyWith(color: c.fgMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: Key('sync-issue-retry-${x.seq}'),
                    tooltip: l.syncIssueRetry,
                    icon: const Icon(PhosphorIconsRegular.arrowClockwise),
                    onPressed: () async {
                      await store.retryIssue(x.seq);
                      ref.read(syncSchedulerProvider).requestNow();
                    },
                  ),
                  IconButton(
                    key: Key('sync-issue-discard-${x.seq}'),
                    tooltip: l.syncIssueDiscard,
                    icon: Icon(PhosphorIconsRegular.trash, color: c.fgNegative),
                    onPressed: () async {
                      final ok = await showAppBottomSheet<bool>(
                        context: context,
                        title: l.syncIssueDiscard,
                        builder: (sheet) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.gutter,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l.syncIssueDiscardBody,
                                style: AppText.body.copyWith(color: c.fgMuted),
                              ),
                              const SizedBox(height: AppSpace.s24),
                              SecondaryButton(
                                key: const Key('sync-issue-discard-ok'),
                                label: l.syncIssueDiscard,
                                destructive: true,
                                onPressed: () => Navigator.pop(sheet, true),
                              ),
                              const SizedBox(height: AppSpace.s4),
                              TertiaryButton(
                                label: l.cancel,
                                expand: true,
                                onPressed: () => Navigator.pop(sheet),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (ok == true) await store.discardIssue(x.seq);
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
