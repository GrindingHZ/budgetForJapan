import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/insights/presentation/providers/insights_providers.dart';
import '../../features/onboarding/domain/onboarding_rules.dart';
import '../di/ai_reading.dart';
import '../di/app_state.dart';
import '../di/providers.dart';
import '../di/repositories.dart';
import '../di/session.dart';
import '../di/suggestions.dart';
import 'routes.dart';

/// App-level lifecycle work while the shell shows:
/// - auto-open (BR-CHK-07): onboarding, then Payment apps, then Check payments
///   when cards wait, at start and on each return from the background;
/// - the capture isolate's writes show (ExternalWrites polls while in front);
/// - the held swipe is written when the app goes to the background (BR-CHK-02);
/// - the tracking pill reads the listener again when the shell shows again
///   (after onboarding, BR-BG-04; trackingStatusProvider reads it on resume);
/// - waiting payments without an AI reading are sent at start, on resume and
///   at sign-in (BR-AIX-06).
class AppLifecycleGate extends ConsumerStatefulWidget {
  const AppLifecycleGate({
    super.key,
    required this.child,
    this.autoOpen = true,
  });

  final Widget child;

  /// Tests turn auto-open off.
  final bool autoOpen;

  @override
  ConsumerState<AppLifecycleGate> createState() => _AppLifecycleGateState();
}

class _AppLifecycleGateState extends ConsumerState<AppLifecycleGate>
    with WidgetsBindingObserver {
  bool _deciding = false;

  /// True after the app went to the background (hidden or paused). A resume
  /// from inactive alone (notification shade, a system dialog) is not an
  /// opening of the app and must not push a screen over the one in use.
  bool _wasInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(externalWritesProvider).start();
    ref.listenManual<bool>(onlineFeaturesEnabledProvider, (previous, next) {
      if (next && previous != true) _readAi();
    });
    _readAi();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The shell shows again after onboarding: access may have been granted
      // while it was away.
      if (mounted) ref.invalidate(trackingStatusProvider);
      _autoOpen();
    });
  }

  void _readAi() => ref.read(aiReadingDrainProvider).run().ignore();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    switch (s) {
      case AppLifecycleState.resumed:
        ref.read(externalWritesProvider).start();
        // A summary may have been written while away (BR-INS-01).
        ref.invalidate(insightsListProvider);
        ref.read(calendarMonthProvider.notifier).refresh();
        // TR-SUG-03: keys the capture worker queued are asked on resume.
        ref.read(suggestionLookupsProvider).onResume().ignore();
        _readAi();
        if (_wasInBackground) {
          _wasInBackground = false;
          _autoOpen();
        }
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        _wasInBackground = true;
        ref.read(paymentChecksProvider).flushHold();
        ref.read(externalWritesProvider).stop();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        ref.read(paymentChecksProvider).flushHold();
    }
  }

  Future<void> _autoOpen() async {
    if (!widget.autoOpen || _deciding || !mounted) return;
    _deciding = true;
    try {
      final prefs = ref.read(prefsProvider);
      final listener = ref.read(listenerControlProvider);
      final apps = ref.read(paymentAppsProvider);
      bool granted;
      try {
        granted = await listener.isAccessGranted();
      } catch (_) {
        granted = false;
      }
      // Payments can arrive while the app is in the background: a fresh read.
      await ref.read(externalWritesProvider).checkNow();
      final target = autoOpenTarget(
        onboardingDone: await prefs.getBool(OnboardingKeys.done) ?? false,
        accessGranted: granted,
        paymentAppsChosen: await apps.chosen(),
        waiting: await ref.read(paymentChecksProvider).visibleCount(),
      );
      if (!mounted || target == null) return;
      final router = GoRouter.of(context);
      final path = switch (target) {
        AutoOpenTarget.onboarding => Routes.onboarding,
        AutoOpenTarget.paymentApps => Routes.paymentApps,
        AutoOpenTarget.checkPayments => Routes.checkPayments,
      };
      final open = _openLocations(router.routerDelegate.currentConfiguration);
      if (open.contains(path) || open.contains(Routes.onboarding)) return;
      if (target == AutoOpenTarget.onboarding) {
        router.go(path);
      } else {
        router.push(path);
      }
    } catch (_) {
      // Auto-open is a convenience; the user can still open the screen.
    } finally {
      _deciding = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The location of every page in the stack. The configuration's `uri` leaves
/// out pages opened with `push`, so a pushed Check payments would be pushed
/// again on each resume.
Set<String> _openLocations(RouteMatchList stack) {
  final out = <String>{};
  void walk(List<RouteMatchBase> matches) {
    for (final m in matches) {
      switch (m) {
        case ImperativeRouteMatch():
          walk(m.matches.matches);
        case ShellRouteMatch():
          walk(m.matches);
        case RouteMatch():
          out.add(m.matchedLocation);
      }
    }
  }

  walk(stack.matches);
  return out;
}
