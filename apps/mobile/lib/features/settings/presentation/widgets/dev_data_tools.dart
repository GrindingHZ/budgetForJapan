import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/dev_tools.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/dev_tools/dev_tools.dart';
import 'settings_tiles.dart';

final _count = NumberFormat.decimalPattern('en_US');
final _dayMonth = DateFormat('d MMM', 'en_US');

/// Developer options → Data: Delete all data, Fill 2026 with sample data
/// (then the insights of its months), Generate insights and Add 3–5 waiting
/// payments. Long work runs behind a blocking progress screen; the waiting
/// payments row shows a spinner at its end.
class DevDataTools extends ConsumerStatefulWidget {
  const DevDataTools({super.key});

  @override
  ConsumerState<DevDataTools> createState() => _DevDataToolsState();
}

class _DevDataToolsState extends ConsumerState<DevDataTools> {
  bool _addingWaiting = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsHeader(l.devDataSection),
        ListCell(
          key: const Key('dev-waiting'),
          title: l.devWaitingTitle,
          description: l.devWaitingDescription,
          onTap: _addingWaiting ? null : _addWaiting,
          end: _addingWaiting
              ? SizedBox.square(
                  key: const Key('dev-waiting-spinner'),
                  dimension: AppSize.iconM - 4,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: context.colors.bgPrimary,
                  ),
                )
              : null,
        ),
        ListCell(
          key: const Key('dev-fill'),
          title: l.devFillTitle,
          description: l.devFillDescription,
          onTap: _fill,
        ),
        ListCell(
          key: const Key('dev-insights'),
          title: l.devInsightsTitle,
          description: l.devInsightsDescription,
          onTap: _generateInsights,
        ),
        ListCell.destructive(
          key: const Key('dev-reset'),
          title: l.devResetTitle,
          description: l.devResetDescription,
          onTap: _reset,
        ),
      ],
    );
  }

  // ------------------------------------------------------- waiting payments

  Future<void> _addWaiting() async {
    final l = context.l10n;
    setState(() => _addingWaiting = true);
    try {
      final added = await ref.read(addWaitingPaymentsProvider)();
      if (mounted) showToast(context, l.devWaitingDone(added));
    } catch (e) {
      if (mounted) showToast(context, SocialErrors.text(l, e), error: true);
    } finally {
      if (mounted) setState(() => _addingWaiting = false);
    }
  }

  // ------------------------------------------------------------ sample year

  Future<void> _fill() async {
    final l = context.l10n;
    final fill = ref.read(fillSampleYearProvider);
    final generate = ref.read(generateInsightsProvider);
    final online = ref.read(onlineFeaturesEnabledProvider);
    final now = ref.read(clockProvider).now();
    String from(SampleRange r) =>
        l.devFillRange(_dayMonth.format(Myt.wall(sampleRangeStart(r, now))));
    final range = await showAppBottomSheet<SampleRange>(
      context: context,
      title: l.devFillSheetTitle,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.s8,
            ),
            child: Text(
              l.devFillSheetBody,
              style: AppText.body.copyWith(color: context.colors.fgMuted),
            ),
          ),
          for (final (r, title) in [
            (SampleRange.year, l.devFillYear),
            (SampleRange.threeMonths, l.devFillThreeMonths),
            (SampleRange.month, l.devFillMonth),
          ])
            ListCell(
              key: Key('dev-fill-${r.name}'),
              title: title,
              description: from(r),
              chevron: true,
              onTap: () => Navigator.pop(context, r),
            ),
        ],
      ),
    );
    if (range == null || !mounted) return;

    final status = ValueNotifier(ProgressStatus(l.devFillProgressTitle));
    void show(FillProgress p) {
      final done = _count.format(p.done);
      final total = _count.format(p.total);
      status.value = ProgressStatus(
        l.devFillProgressTitle,
        detail: p.syncing
            ? l.devFillSyncing(done, total)
            : l.devFillAdding(done, total),
        fraction: p.total == 0 ? null : p.done / p.total,
      );
    }

    int? insights;
    Object? insightsError;
    try {
      final result = await runWithBlockingProgress(
        context,
        status: status,
        task: () async {
          final r = await fill(range: range, onProgress: show);
          if (!r.synced) return r;
          // The fill stays whatever happens to the insights.
          try {
            insights = await generate(
              monthsFrom(sampleRangeStart(range, now), now),
              onProgress: (p) => status.value = _insightsStatus(l, p),
            );
          } catch (e) {
            insightsError = e;
          }
          return r;
        },
      );
      if (!mounted) return;
      final count = _count.format(result.added);
      final error = insightsError;
      if (error != null) {
        showToast(
          context,
          l.devFillInsightsFailed(count, _insightsError(l, error)),
          error: true,
        );
      } else if (insights != null) {
        showToast(context, l.devFillDoneInsights(count, insights!));
      } else {
        showToast(
          context,
          online
              ? l.devFillDoneNotSynced(count)
              : l.devFillDoneSignedOut(count),
        );
      }
    } on SampleYearExists {
      if (mounted) showToast(context, l.devFillExists, error: true);
    } catch (e) {
      if (mounted) showToast(context, SocialErrors.text(l, e), error: true);
    }
  }

  // ------------------------------------------------------------- insights

  /// Last month and this month, written now.
  Future<void> _generateInsights() async {
    final l = context.l10n;
    if (!ref.read(onlineFeaturesEnabledProvider)) {
      showToast(context, l.devInsightsSignedOut, error: true);
      return;
    }
    final current = YearMonth.ofInstant(ref.read(clockProvider).now());
    final status = ValueNotifier(
      ProgressStatus(l.devInsightsProgressTitle, detail: l.devInsightsSyncing),
    );
    try {
      final written = await runWithBlockingProgress(
        context,
        status: status,
        task: () => ref.read(generateInsightsProvider).call([
          current.plusMonths(-1),
          current,
        ], onProgress: (p) => status.value = _insightsStatus(l, p)),
      );
      if (mounted) showToast(context, l.devInsightsDone(written));
    } catch (e) {
      if (mounted) showToast(context, _insightsError(l, e), error: true);
    }
  }

  static ProgressStatus _insightsStatus(
    AppLocalizations l,
    InsightsProgress p,
  ) => p.syncing
      ? ProgressStatus(l.devInsightsProgressTitle, detail: l.devInsightsSyncing)
      : ProgressStatus(
          l.devInsightsProgressTitle,
          detail: l.devInsightsWriting(p.current, p.total),
          fraction: (p.current - 1) / p.total,
        );

  static String _insightsError(AppLocalizations l, Object e) => switch (e) {
    InsightsSignedOut() => l.devInsightsSignedOut,
    InsightsNotSynced(:final failure) => l.devInsightsNotSynced(
      failure == null ? l.errGeneric('SYNC') : SocialErrors.text(l, failure),
    ),
    ApiFailure(code: ApiErrorCode.aiUnavailable) => l.devInsightsAiUnavailable,
    ApiFailure(code: ApiErrorCode.rateLimited) => l.devInsightsRateLimited,
    _ => SocialErrors.text(l, e),
  };

  // --------------------------------------------------------------- reset

  Future<void> _reset() async {
    final l = context.l10n;
    final online = ref.read(onlineFeaturesEnabledProvider);
    final done = await showAppBottomSheet<bool>(
      context: context,
      title: l.devResetSheetTitle,
      builder: (sheet) => _ConfirmSheet(
        body: online ? l.devResetSheetBody : l.devResetSheetBodyOffline,
        confirm: l.devResetConfirm,
        busyLabel: l.devResetDeleting,
        confirmKey: const Key('dev-reset-confirm'),
        destructive: true,
        onConfirm: () async {
          final ok = await _runReset(online);
          if (sheet.mounted) Navigator.pop(sheet, ok);
        },
      ),
    );
    if (done != true || !mounted) return;
    showToast(context, l.devResetDone);
    context.go(Routes.home);
  }

  /// True when everything was deleted; an error shows as a toast.
  Future<bool> _runReset(bool online) async {
    final l = context.l10n;
    String step(ResetStep s) => switch (s) {
      ResetStep.server => l.devResetStepServer,
      ResetStep.phone => l.devResetStepPhone,
      ResetStep.sync => l.devResetStepSync,
    };
    final status = ValueNotifier(
      ProgressStatus(
        l.devResetProgressTitle,
        detail: step(online ? ResetStep.server : ResetStep.phone),
      ),
    );
    try {
      await runWithBlockingProgress<void>(
        context,
        status: status,
        task: () => ref
            .read(resetAllDataProvider)
            .call(
              onStep: (s) => status.value = ProgressStatus(
                l.devResetProgressTitle,
                detail: step(s),
              ),
            ),
      );
      return true;
    } catch (e) {
      if (mounted) showToast(context, SocialErrors.text(l, e), error: true);
      return false;
    }
  }
}

/// A confirm sheet: muted body, the action pill and Cancel. While
/// [onConfirm] runs, the pill shows its spinner and the sheet stays.
class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({
    required this.body,
    required this.confirm,
    required this.confirmKey,
    required this.onConfirm,
    this.busyLabel,
    this.destructive = false,
  });

  final String body;
  final String confirm;
  final String? busyLabel;
  final Key confirmKey;
  final bool destructive;
  final Future<void> Function() onConfirm;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  bool _busy = false;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    try {
      await widget.onConfirm();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final label = widget.confirm;
    return PopScope(
      canPop: !_busy,
      child: AbsorbPointer(
        absorbing: _busy,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.body,
                style: AppText.body.copyWith(color: context.colors.fgMuted),
              ),
              const SizedBox(height: AppSpace.s24),
              if (widget.destructive)
                SecondaryButton(
                  key: widget.confirmKey,
                  label: label,
                  destructive: true,
                  loading: _busy,
                  loadingLabel: widget.busyLabel,
                  onPressed: _confirm,
                )
              else
                PrimaryButton(
                  key: widget.confirmKey,
                  label: label,
                  loading: _busy,
                  loadingLabel: widget.busyLabel,
                  onPressed: _confirm,
                ),
              const SizedBox(height: AppSpace.s4),
              TertiaryButton(
                label: l.cancel,
                expand: true,
                onPressed: _busy ? null : () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
