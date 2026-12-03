import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/platform/listener_control.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../capture/domain/rules/payment_rules.dart';
import '../../../capture/domain/rules/types.dart';
import '../providers/troubleshooting_providers.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings → Troubleshooting (BR-BG-02/04): tracking state and restart, the
/// battery and Xiaomi steps, the Force-stop warning, the notification log and
/// a notification tester.
class TroubleshootingScreen extends ConsumerStatefulWidget {
  const TroubleshootingScreen({super.key});

  @override
  ConsumerState<TroubleshootingScreen> createState() =>
      _TroubleshootingScreenState();
}

class _TroubleshootingScreenState extends ConsumerState<TroubleshootingScreen>
    with WidgetsBindingObserver {
  final _sample = TextEditingController();
  String? _reconnect;
  String? _parserResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sample.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      ref.invalidate(trackingStatusProvider);
      ref.invalidate(backgroundFactsProvider);
    }
  }

  Future<void> _restart() async {
    final l = context.l10n;
    ReconnectResult result;
    try {
      result = await ref.read(listenerControlProvider).reconnect();
    } catch (_) {
      result = ReconnectResult.failed;
    }
    setState(
      () => _reconnect = switch (result) {
        ReconnectResult.attempted => l.reconnectAttempted,
        ReconnectResult.accessNotGranted => l.reconnectNoAccess,
        ReconnectResult.throttled => l.reconnectThrottled,
        ReconnectResult.failed => l.reconnectFailed,
      },
    );
    ref.invalidate(trackingStatusProvider);
  }

  void _test() {
    final l = context.l10n;
    final text = _sample.text.trim();
    final match = PaymentRules.match('', text);
    setState(
      () => _parserResult = switch (match) {
        Matched(:final expense, :final format) => [
          expense.transactionType == TransactionType.receive
              ? l.received
              : l.spent,
          Money.rm(expense.amount),
          expense.merchant ?? l.unknownShop,
          format == CaptureFormat.known ? l.parserKnown : l.parserGeneric,
          if (!expense.directionClear) l.directionUnclear,
        ].join(' · '),
        NoMatch() => l.parserNoMatch,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final status = ref.watch(trackingStatusProvider).value;
    final facts = ref.watch(backgroundFactsProvider).value;
    final listener = ref.read(listenerControlProvider);
    final access = status?.accessGranted == true;
    final connected = status?.connected == true;
    final battery = facts?.batteryUnrestricted == true;
    Widget state(bool ok, IconData okIcon, IconData badIcon) =>
        IconCircle.category(
          ok ? okIcon : badIcon,
          tint: ok ? c.fgPositive : c.fgNegative,
        );
    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s40),
        children: [
          LargeTitle(l.troubleshootingTitle),
          SectionHeader(title: l.tsTrackingSection),
          ListCell(
            key: const Key('ts-access'),
            media: state(
              access,
              PhosphorIconsRegular.check,
              PhosphorIconsRegular.warningCircle,
            ),
            title: l.notificationAccess,
            description: access ? l.accessOn : l.accessOff,
            end: TertiaryButton(
              label: l.tsOpen,
              compact: true,
              onPressed: listener.openAccessSettings,
            ),
          ),
          ListCell(
            media: state(
              connected,
              PhosphorIconsRegular.link,
              PhosphorIconsRegular.linkBreak,
            ),
            title: connected ? l.listenerConnected : l.listenerDisconnected,
          ),
          ListCell(
            key: const Key('ts-restart'),
            media: const IconCircle(PhosphorIconsRegular.arrowsClockwise),
            title: l.restartTracking,
            description: _reconnect ?? l.restartTrackingBody,
            onTap: _restart,
          ),
          ListCell.navigation(
            media: const IconCircle(PhosphorIconsRegular.listBullets),
            title: l.notificationLogTitle,
            onTap: () => context.push(Routes.notificationLog),
          ),
          SectionHeader(title: l.onbRunningTitle),
          GuideTile(
            key: const Key('ts-force-stop'),
            media: IconCircle.category(
              PhosphorIconsRegular.warning,
              tint: c.fgWarning,
            ),
            title: l.forceStopTitle,
            body: l.forceStopBody,
          ),
          GuideTile(
            media: battery
                ? IconCircle.category(
                    PhosphorIconsRegular.check,
                    tint: c.fgPositive,
                  )
                : const IconCircle(PhosphorIconsRegular.batteryFull),
            title: l.batteryTitle,
            body: battery ? l.batteryDone : l.batteryBody,
            actionLabel: l.openBatterySettings,
            onAction: listener.openBatteryOptimizationSettings,
          ),
          if (facts?.xiaomi == true)
            GuideTile(
              key: const Key('ts-xiaomi'),
              media: const IconCircle(PhosphorIconsRegular.rocketLaunch),
              title: l.xiaomiTitle,
              body: l.xiaomiBody,
              actionLabel: l.openAutostart,
              onAction: listener.openBackgroundSettings,
            ),
          SectionHeader(title: l.testNotification),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.testNotificationBody,
                  style: AppText.body.copyWith(color: c.fgMuted),
                ),
                const SizedBox(height: AppSpace.s16),
                AppTextField(
                  key: const Key('ts-sample'),
                  label: l.notificationText,
                  controller: _sample,
                  maxLines: 4,
                ),
                const SizedBox(height: AppSpace.s16),
                SecondaryButton(
                  key: const Key('ts-test'),
                  label: l.testButton,
                  onPressed: _test,
                ),
                if (_parserResult != null) ...[
                  const SizedBox(height: AppSpace.s16),
                  AppCard(
                    style: AppCardStyle.filled,
                    child: Text(
                      _parserResult!,
                      key: const Key('ts-result'),
                      style: AppText.money(AppText.body).copyWith(color: c.fg),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
