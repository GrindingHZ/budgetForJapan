import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/config/env.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/platform/device_control.dart';
import '../../domain/rules/payment_rules.dart';

/// The apps ticked on first open (BR-CAP-01): the known payment apps, plus the
/// Fake Bank generic flavor in dev builds (TR-SIM-01).
Set<String> preselectPackages({required bool dev}) => {
  ...PaymentRules.preselectPackages,
  if (dev) PaymentPackages.fakeGeneric,
};

/// Installed preselected apps first, then by label (Koban sortApps).
List<InstalledApp> sortApps(List<InstalledApp> apps, Set<String> preselect) =>
    [...apps]..sort((a, b) {
      final byPreselect = (preselect.contains(a.packageName) ? 0 : 1).compareTo(
        preselect.contains(b.packageName) ? 0 : 1,
      );
      if (byPreselect != 0) return byPreselect;
      final byLabel = a.label.toLowerCase().compareTo(b.label.toLowerCase());
      return byLabel != 0 ? byLabel : a.packageName.compareTo(b.packageName);
    });

/// First open: the installed preselected apps. Later: the stored list (Koban).
Set<String> initialSelection({
  required bool chosen,
  required Set<String> allowlist,
  required Set<String> installed,
  required Set<String> preselect,
}) => chosen ? allowlist : preselect.intersection(installed);

class PaymentAppsState {
  const PaymentAppsState({
    this.apps,
    this.selected = const {},
    this.query = '',
  });

  /// Null while the apps load.
  final List<InstalledApp>? apps;
  final Set<String> selected;
  final String query;

  /// The apps whose label contains the search text, case ignored.
  List<InstalledApp> get shown {
    final q = query.trim().toLowerCase();
    return [
      for (final a in apps ?? const <InstalledApp>[])
        if (a.label.toLowerCase().contains(q)) a,
    ];
  }

  PaymentAppsState copyWith({
    List<InstalledApp>? apps,
    Set<String>? selected,
    String? query,
  }) => PaymentAppsState(
    apps: apps ?? this.apps,
    selected: selected ?? this.selected,
    query: query ?? this.query,
  );
}

class PaymentAppsController extends Notifier<PaymentAppsState> {
  @override
  PaymentAppsState build() {
    Future.microtask(_load);
    return const PaymentAppsState();
  }

  Future<void> _load() async {
    final preselect = preselectPackages(dev: !Env.isProd);
    List<InstalledApp> installed;
    try {
      installed = await ref.read(deviceControlProvider).installedApps();
    } catch (_) {
      installed = const [];
    }
    final apps = sortApps(installed, preselect);
    final paymentApps = ref.read(paymentAppsProvider);
    final selected = initialSelection(
      chosen: await paymentApps.chosen(),
      allowlist: await paymentApps.load(),
      installed: {for (final a in apps) a.packageName},
      preselect: preselect,
    );
    state = state.copyWith(apps: apps, selected: selected);
  }

  void setQuery(String q) => state = state.copyWith(query: q);

  void toggle(String packageName) {
    final s = state.selected;
    state = state.copyWith(
      selected: s.contains(packageName)
          ? ({...s}..remove(packageName))
          : {...s, packageName},
    );
  }

  /// Stores the ticked apps and sends them to the native listener.
  Future<void> save() => ref.read(paymentAppsProvider).save(state.selected);
}

final paymentAppsControllerProvider =
    NotifierProvider.autoDispose<PaymentAppsController, PaymentAppsState>(
      PaymentAppsController.new,
    );
