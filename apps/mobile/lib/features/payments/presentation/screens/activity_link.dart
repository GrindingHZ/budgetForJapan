import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/activity_request.dart';

/// Applies an Activity link of the router (`/activity?filter=uncategorized&
/// month=2026-11&t=…` or `filter=category&category=food&…`, see
/// [ActivityRequest]) once to the Activity filter, then shows [child]. A link
/// opened with [goActivity] is already applied; this catches the others
/// (deep links, a plain `go`).
class ActivityLink extends ConsumerStatefulWidget {
  const ActivityLink({super.key, required this.query, required this.child});

  final Map<String, String> query;
  final Widget child;

  @override
  ConsumerState<ActivityLink> createState() => _ActivityLinkState();
}

class _ActivityLinkState extends ConsumerState<ActivityLink> {
  @override
  void initState() {
    super.initState();
    _apply();
  }

  @override
  void didUpdateWidget(ActivityLink old) {
    super.didUpdateWidget(old);
    _apply();
  }

  void _apply() {
    final request = ActivityRequest.fromQuery(widget.query);
    if (request == null) return;
    if (ref.read(activityRequestProvider)?.key == request.key) return;
    // After the frame: a provider is not changed while widgets build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(activityRequestProvider)?.key == request.key) return;
      ref.read(activityRequestProvider.notifier).set(request);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
