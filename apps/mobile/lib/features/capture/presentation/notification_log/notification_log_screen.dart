import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/platform/capture_host.dart';
import '../../../../core/platform/listener_control.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../domain/rules/card_mask.dart';
import 'notification_log_controller.dart';

/// The text of a disposition.
String dispositionLabel(AppLocalizations l, NotificationDisposition d) =>
    switch (d) {
      NotificationDisposition.waiting => l.dispWaiting,
      NotificationDisposition.pending => l.dispPending,
      NotificationDisposition.skippedAllowlist => l.dispAllowlist,
      NotificationDisposition.skippedNoRule => l.dispNoRule,
      NotificationDisposition.skippedDuplicate => l.dispDuplicate,
      NotificationDisposition.skippedGroupSummary => l.dispSummary,
      NotificationDisposition.skippedEmpty => l.dispEmpty,
      NotificationDisposition.skippedError => l.dispError,
      NotificationDisposition.infoOnly => l.dispInfo,
    };

/// Notification log (BR-CAP-03): the latest 200 notifications of the ticked
/// apps, with what BoLui did with each.
class NotificationLogScreen extends ConsumerWidget {
  const NotificationLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final state = ref.watch(notificationLogControllerProvider);
    final controller = ref.read(notificationLogControllerProvider.notifier);
    final now = ref.watch(clockProvider).now();
    final rows = state.rows;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.notificationLogTitle),
        actions: [
          IconButton(
            tooltip: l.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: controller.refresh,
          ),
          IconButton(
            key: const Key('log-clear'),
            tooltip: l.clearLog,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: controller.clear,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: BoLuiSpace.m,
                vertical: BoLuiSpace.s,
              ),
              children: [
                for (final f in LogFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: BoLuiSpace.s),
                    child: ChoiceChip(
                      key: Key('log-filter-${f.name}'),
                      label: Text(switch (f) {
                        LogFilter.all => l.logFilterAll,
                        LogFilter.waiting => l.logFilterWaiting,
                        LogFilter.notPayment => l.logFilterNotPayment,
                        LogFilter.noText => l.logFilterNoText,
                      }),
                      selected: state.filter == f,
                      onSelected: (_) => controller.setFilter(f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: rows == null
                ? const Center(child: CircularProgressIndicator())
                : state.shown.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(BoLuiSpace.l),
                      child: Text(
                        l.logEmpty,
                        textAlign: TextAlign.center,
                        style: BoLuiType.body.copyWith(color: c.muted),
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: state.shown.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, i) => _LogRow(
                      row: state.shown[i],
                      now: now,
                      forced: state.forced.contains(state.shown[i].id),
                      onForce: () async {
                        final ok = await controller.force(state.shown[i]);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok ? l.madeCard : l.noAmountInText),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LogRow extends ConsumerWidget {
  const _LogRow({
    required this.row,
    required this.now,
    required this.forced,
    required this.onForce,
  });

  final LoggedNotification row;
  final DateTime now;
  final bool forced;
  final VoidCallback onForce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final app =
        ref.watch(appLabelsProvider(row.packageName)).value ?? row.packageName;
    final waiting =
        row.disposition == NotificationDisposition.waiting || forced;
    return ListTile(
      key: Key('log-${row.id}'),
      isThreeLine: true,
      title: Text(
        '$app · ${DateLabels.dayTime(row.postTime, now: now)}',
        style: BoLuiType.label,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            maskCardDigits(row.body),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: BoLuiSpace.xs),
          Text(
            forced ? l.madeCard : dispositionLabel(l, row.disposition),
            style: BoLuiType.caption.copyWith(
              color: waiting ? c.received : c.muted,
            ),
          ),
        ],
      ),
      trailing: !forced && canForce(row)
          ? TextButton(
              key: Key('force-${row.id}'),
              onPressed: onForce,
              child: Text(l.itIsAPayment),
            )
          : null,
    );
  }
}
