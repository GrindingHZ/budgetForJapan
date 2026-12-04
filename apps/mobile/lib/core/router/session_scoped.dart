import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/session.dart';

/// Builds [child] from scratch when the signed-in account changes or its
/// data is wiped, so widget state of a tab (the Social sub-tab, scroll
/// positions) does not carry over.
class SessionScoped extends ConsumerWidget {
  const SessionScoped({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyedSubtree(
    key: ValueKey((
      ref.watch(sessionUserIdProvider),
      ref.watch(accountDataGenerationProvider),
    )),
    child: child,
  );
}
