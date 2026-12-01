import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import 'payment_apps_controller.dart';

/// Payment apps (BR-CAP-01): BoLui reads notifications only from the ticked apps.
class PaymentAppsScreen extends ConsumerWidget {
  const PaymentAppsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final state = ref.watch(paymentAppsControllerProvider);
    final controller = ref.read(paymentAppsControllerProvider.notifier);
    final apps = state.apps;
    return Scaffold(
      appBar: AppBar(title: Text(l.paymentAppsTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              0,
              BoLuiSpace.m,
              BoLuiSpace.s,
            ),
            child: Text(
              state.selected.isEmpty ? l.paymentAppsNone : l.paymentAppsBody,
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
            child: TextField(
              key: const Key('apps-search'),
              decoration: InputDecoration(
                hintText: l.paymentAppsSearch,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: controller.setQuery,
            ),
          ),
          Expanded(
            child: apps == null
                ? const Center(child: CircularProgressIndicator())
                : state.shown.isEmpty
                ? Center(child: Text(l.paymentAppsEmpty))
                : ListView(
                    children: [
                      for (final a in state.shown)
                        CheckboxListTile(
                          key: Key('app-${a.packageName}'),
                          value: state.selected.contains(a.packageName),
                          onChanged: (_) => controller.toggle(a.packageName),
                          secondary: a.icon == null
                              ? const Icon(Icons.apps)
                              : Image.memory(a.icon!, width: 36, height: 36),
                          title: Text(a.label),
                          subtitle: Text(
                            a.packageName,
                            style: BoLuiType.caption.copyWith(color: c.muted),
                          ),
                        ),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('apps-save'),
                  onPressed: apps == null
                      ? null
                      : () async {
                          await controller.save();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l.paymentAppsSaved)),
                          );
                          await Navigator.of(context).maybePop(true);
                        },
                  child: Text(l.save),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
