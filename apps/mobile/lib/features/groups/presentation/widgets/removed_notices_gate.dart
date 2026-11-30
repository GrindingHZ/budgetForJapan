import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../../core/l10n/l10n.dart';
import '../../domain/entities/group.dart';

/// BR-GRP-05 / TC-GRP-09: "You were removed from `<group>`" once. The notices
/// are read on app start, when online features turn on and on each resume;
/// the server consumes them, so each one shows once.
class RemovedNoticesGate extends ConsumerStatefulWidget {
  const RemovedNoticesGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<RemovedNoticesGate> createState() => _RemovedNoticesGateState();
}

class _RemovedNoticesGateState extends ConsumerState<RemovedNoticesGate>
    with WidgetsBindingObserver {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_busy || !mounted || !ref.read(onlineFeaturesEnabledProvider)) return;
    _busy = true;
    try {
      final List<RemovedNotice> notices;
      try {
        notices = await ref.read(groupsRepositoryProvider).takeNotices();
      } catch (_) {
        return; // Offline: the server keeps them for the next try.
      }
      if (notices.isEmpty || !mounted) return;
      ref.invalidate(myGroupsProvider);
      for (final n in notices) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) {
            final l = context.l10n;
            return AlertDialog(
              key: const Key('removed-notice'),
              content: Text(l.groupRemovedNotice(n.groupName)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.done),
                ),
              ],
            );
          },
        );
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(onlineFeaturesEnabledProvider, (prev, next) {
      if (next && prev != true) _check();
    });
    return widget.child;
  }
}
