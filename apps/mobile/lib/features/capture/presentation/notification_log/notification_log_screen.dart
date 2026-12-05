import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/platform/capture_host.dart';
import '../../../../core/platform/listener_control.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/repositories/pending_payment_repository.dart';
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
      NotificationDisposition.skippedNotPayment => l.dispNotPayment,
      NotificationDisposition.infoOnly => l.dispInfo,
    };

/// Notification log (BR-CAP-03): the latest 200 notifications of the ticked
/// apps, with what BoLui did with each.
class NotificationLogScreen extends ConsumerWidget {
  const NotificationLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(notificationLogControllerProvider);
    final controller = ref.read(notificationLogControllerProvider.notifier);
    final now = ref.watch(clockProvider).now();
    final rows = state.rows;
    return Scaffold(
      appBar: AppTopBar(
        title: l.notificationLogTitle,
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l.refresh,
              icon: const Icon(PhosphorIconsRegular.arrowClockwise),
              onPressed: controller.refresh,
            ),
            IconButton(
              key: const Key('log-clear'),
              tooltip: l.clearLog,
              icon: const Icon(PhosphorIconsRegular.trash),
              onPressed: controller.clear,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: AppSize.controlCompact + AppSpace.s24,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter,
                vertical: AppSpace.s12,
              ),
              children: [
                for (final f in LogFilter.values)
                  _FilterPill(
                    key: Key('log-filter-${f.name}'),
                    label: switch (f) {
                      LogFilter.all => l.logFilterAll,
                      LogFilter.waiting => l.logFilterWaiting,
                      LogFilter.notPayment => l.logFilterNotPayment,
                      LogFilter.noText => l.logFilterNoText,
                    },
                    selected: state.filter == f,
                    onTap: () => controller.setFilter(f),
                  ),
              ],
            ),
          ),
          Expanded(
            child: rows == null
                ? const Center(child: CircularProgressIndicator())
                : state.shown.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        illustration: BoLuiIllustration.readNotifications,
                        title: l.logEmptyTitle,
                        body: l.logEmptyBody,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: AppSpace.s24),
                    itemCount: state.shown.length,
                    itemBuilder: (context, i) => _LogRow(
                      row: state.shown[i],
                      now: now,
                      forced: state.forced.contains(state.shown[i].id),
                      onForce: () async {
                        final ok = await controller.force(state.shown[i]);
                        if (!context.mounted) return;
                        showToast(
                          context,
                          ok ? l.madeCard : l.noAmountInText,
                          error: !ok,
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.s8),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? c.bgPrimaryWash : c.bgSecondary,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: AppText.label1.copyWith(
                    color: selected ? c.fgPrimary : c.fg,
                  ),
                ),
              ),
            ),
          ),
        ),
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
    final c = context.colors;
    final app =
        ref.watch(appLabelsProvider(row.packageName)).value ?? row.packageName;
    final outcome = ref.watch(
      notificationLogControllerProvider.select((s) => s.outcomes[row.id]),
    );
    final waiting =
        (row.disposition == NotificationDisposition.waiting &&
            outcome == null) ||
        forced;
    return Padding(
      key: Key('log-${row.id}'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconCircle(PhosphorIconsRegular.bellSimple),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        app,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headline.copyWith(color: c.fg),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Text(
                      DateLabels.dayTime(row.postTime, now: now),
                      style: AppText.money(
                        AppText.label2,
                      ).copyWith(color: c.fgMuted),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  maskCardDigits(row.body),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label2.copyWith(color: c.fgMuted),
                ),
                const SizedBox(height: AppSpace.s8),
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(
                      label: forced
                          ? l.madeCard
                          : switch (outcome) {
                              CardOutcome.saved => l.dispSaved,
                              CardOutcome.notPayment => l.notAPayment,
                              null => dispositionLabel(l, row.disposition),
                            },
                      tone: waiting ? StatusTone.positive : StatusTone.neutral,
                    ),
                    if (!forced && canForce(row))
                      TertiaryButton(
                        key: Key('force-${row.id}'),
                        label: l.itIsAPayment,
                        icon: PhosphorIconsBold.plus,
                        compact: true,
                        onPressed: onForce,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
