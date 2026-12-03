import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../domain/entities/sync_models.dart';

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
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final status = ref.watch(syncStatusProvider).value ?? SyncStatus.empty;
    final run =
        ref.watch(syncRunStateProvider).value ??
        ref.read(syncSchedulerProvider).state;
    final upgrade = ref.watch(upgradeRequiredProvider);
    final skew = ref.watch(clockSkewProvider);
    final now = ref.watch(clockProvider).now();
    final c = BoLuiColors.of(context);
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
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsSync)),
      body: ListView(
        children: [
          if (upgrade)
            ListTile(
              key: const Key('sync-upgrade'),
              leading: Icon(Icons.system_update, color: c.danger),
              title: Text(l.updateRequiredBanner),
              onTap: () => context.pushOnce(Routes.updates),
            ),
          if (skew)
            ListTile(
              key: const Key('sync-clock-skew'),
              leading: Icon(Icons.schedule, color: c.warn),
              title: Text(l.clockSkewBanner),
            ),
          if (!online)
            ListTile(
              key: const Key('sync-signed-out'),
              title: Text(l.syncSignedOut),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.pushOnce(Routes.signIn),
            )
          else
            ListTile(key: const Key('sync-state'), title: Text(stateText)),
          ListTile(
            title: Text(l.syncPending),
            trailing: Text(
              '${status.pending}',
              key: const Key('sync-pending'),
              style: BoLuiType.title,
            ),
          ),
          ListTile(
            title: Text(l.syncLastPush),
            subtitle: Text(syncTimeText(context, status.lastPushAt, now)),
          ),
          ListTile(
            title: Text(l.syncLastPull),
            subtitle: Text(syncTimeText(context, status.lastPullAt, now)),
          ),
          ListTile(
            title: Text(l.syncLastSuccess),
            subtitle: Text(syncTimeText(context, status.lastSuccessAt, now)),
          ),
          const Divider(),
          ListTile(
            key: const Key('sync-issues'),
            leading: Icon(
              Icons.error_outline,
              color: status.issues > 0 ? c.danger : c.muted,
            ),
            title: Text(l.syncIssues),
            trailing: Text('${status.issues}', style: BoLuiType.title),
            onTap: () => context.pushOnce(Routes.syncIssues),
          ),
          Padding(
            padding: const EdgeInsets.all(BoLuiSpace.m),
            child: FilledButton(
              key: const Key('sync-now'),
              onPressed: online && run.phase != SyncPhase.running
                  ? () => ref.read(syncSchedulerProvider).requestNow()
                  : null,
              child: Text(l.syncNow),
            ),
          ),
        ],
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
    final issues = ref.watch(syncIssuesProvider).value ?? const <SyncIssue>[];
    final store = ref.read(syncStoreProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.syncIssues)),
      body: issues.isEmpty
          ? Center(child: Text(l.syncIssuesEmpty))
          : ListView.separated(
              itemCount: issues.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final x = issues[i];
                return ListTile(
                  key: Key('sync-issue-${x.seq}'),
                  title: Text(entityName(l, x.entity)),
                  subtitle: Text(
                    [
                      errorText(l, x.errorCode),
                      if (x.errorMessage.isNotEmpty) x.errorMessage,
                    ].join('\n'),
                  ),
                  isThreeLine: x.errorMessage.isNotEmpty,
                  trailing: Wrap(
                    children: [
                      IconButton(
                        key: Key('sync-issue-retry-${x.seq}'),
                        tooltip: l.syncIssueRetry,
                        icon: const Icon(Icons.refresh),
                        onPressed: () async {
                          await store.retryIssue(x.seq);
                          ref.read(syncSchedulerProvider).requestNow();
                        },
                      ),
                      IconButton(
                        key: Key('sync-issue-discard-${x.seq}'),
                        tooltip: l.syncIssueDiscard,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              content: Text(l.syncIssueDiscardBody),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(l.cancel),
                                ),
                                FilledButton(
                                  key: const Key('sync-issue-discard-ok'),
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(l.syncIssueDiscard),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) await store.discardIssue(x.seq);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
