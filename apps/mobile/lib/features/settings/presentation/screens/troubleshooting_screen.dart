import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/platform/listener_control.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../capture/domain/rules/payment_rules.dart';
import '../../../capture/domain/rules/types.dart';
import '../providers/troubleshooting_providers.dart';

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
    final c = BoLuiColors.of(context);
    final status = ref.watch(trackingStatusProvider).value;
    final facts = ref.watch(backgroundFactsProvider).value;
    final listener = ref.read(listenerControlProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.troubleshootingTitle)),
      body: ListView(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  key: const Key('ts-access'),
                  leading: Icon(
                    status?.accessGranted == true
                        ? Icons.check_circle
                        : Icons.error_outline,
                    color: status?.accessGranted == true
                        ? c.received
                        : c.danger,
                  ),
                  title: Text(l.notificationAccess),
                  subtitle: Text(
                    status?.accessGranted == true ? l.accessOn : l.accessOff,
                  ),
                  trailing: TextButton(
                    onPressed: listener.openAccessSettings,
                    child: Text(l.openAccessSettings),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    status?.connected == true ? Icons.link : Icons.link_off,
                    color: status?.connected == true ? c.received : c.danger,
                  ),
                  title: Text(
                    status?.connected == true
                        ? l.listenerConnected
                        : l.listenerDisconnected,
                  ),
                ),
                ListTile(
                  key: const Key('ts-restart'),
                  leading: const Icon(Icons.sync),
                  title: Text(l.restartTracking),
                  subtitle: Text(_reconnect ?? l.restartTrackingBody),
                  onTap: _restart,
                ),
                ListTile(
                  leading: const Icon(Icons.list_alt),
                  title: Text(l.notificationLogTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Routes.notificationLog),
                ),
              ],
            ),
          ),
          const SizedBox(height: BoLuiSpace.m),
          _InfoCard(
            key: const Key('ts-force-stop'),
            icon: Icons.warning_amber_outlined,
            color: c.warn,
            title: l.forceStopTitle,
            body: l.forceStopBody,
          ),
          const SizedBox(height: BoLuiSpace.m),
          _InfoCard(
            icon: Icons.battery_charging_full,
            color: facts?.batteryUnrestricted == true ? c.received : c.warn,
            title: l.batteryTitle,
            body: facts?.batteryUnrestricted == true
                ? l.batteryDone
                : l.batteryBody,
            action: TextButton(
              onPressed: listener.openBatteryOptimizationSettings,
              child: Text(l.openBatterySettings),
            ),
          ),
          if (facts?.xiaomi == true) ...[
            const SizedBox(height: BoLuiSpace.m),
            _InfoCard(
              key: const Key('ts-xiaomi'),
              icon: Icons.rocket_launch_outlined,
              color: c.warn,
              title: l.xiaomiTitle,
              body: l.xiaomiBody,
              action: TextButton(
                onPressed: listener.openBackgroundSettings,
                child: Text(l.openAutostart),
              ),
            ),
          ],
          const SizedBox(height: BoLuiSpace.m),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.testNotification, style: BoLuiType.title),
                  const SizedBox(height: BoLuiSpace.s),
                  Text(
                    l.testNotificationBody,
                    style: BoLuiType.body.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: BoLuiSpace.s),
                  TextField(
                    key: const Key('ts-sample'),
                    controller: _sample,
                    minLines: 3,
                    maxLines: null,
                    decoration: InputDecoration(labelText: l.notificationText),
                  ),
                  const SizedBox(height: BoLuiSpace.s),
                  OutlinedButton(
                    key: const Key('ts-test'),
                    onPressed: _test,
                    child: Text(l.testButton),
                  ),
                  if (_parserResult != null)
                    Padding(
                      padding: const EdgeInsets.only(top: BoLuiSpace.s),
                      child: Text(_parserResult!, key: const Key('ts-result')),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: BoLuiSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: BoLuiType.label),
                const SizedBox(height: BoLuiSpace.xs),
                Text(body, style: BoLuiType.body),
                ?action,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
