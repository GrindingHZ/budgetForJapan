import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/utils/periods.dart';
import '../providers/activity_controller.dart';

/// Applies an Activity link of the router (`/activity?filter=uncategorized&
/// month=2026-11&t=…` or `filter=category&category=food&…`, see
/// [Routes.activityUncategorized] and [Routes.activityCategory]) once to the
/// Activity filter, then shows [child]. Other features open a filtered Activity only
/// through the router (TR-ARC-04).
class ActivityLink extends ConsumerStatefulWidget {
  const ActivityLink({super.key, required this.query, required this.child});

  final Map<String, String> query;
  final Widget child;

  @override
  ConsumerState<ActivityLink> createState() => _ActivityLinkState();
}

class _ActivityLinkState extends ConsumerState<ActivityLink> {
  String? _applied;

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
    final q = widget.query;
    final filter = q['filter'];
    final category = q['category'];
    if (filter != 'uncategorized' &&
        !(filter == 'category' && (category ?? '').isNotEmpty)) {
      return;
    }
    final key = '$filter|$category|${q['month']}|${q['t']}';
    if (key == _applied) return;
    _applied = key;
    final month = _parseMonth(q['month']);
    if (month == null) return;
    // After the frame: a provider is not changed while widgets build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = ref.read(activityControllerProvider.notifier);
      if (filter == 'category') {
        c.showCategory(month, category!);
      } else {
        c.showUncategorized(month);
      }
    });
  }

  static YearMonth? _parseMonth(String? v) {
    final m = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(v ?? '');
    if (m == null) return null;
    final month = int.parse(m.group(2)!);
    if (month < 1 || month > 12) return null;
    return YearMonth(int.parse(m.group(1)!), month);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
