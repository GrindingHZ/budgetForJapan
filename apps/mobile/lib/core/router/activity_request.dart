import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../utils/periods.dart';

/// What a link to Activity asks to show: one month's uncategorized payments
/// ([categoryId] null) or one category's. Parsed from the query of
/// [Routes.activityUncategorized] / [Routes.activityCategory].
class ActivityRequest {
  const ActivityRequest({required this.month, this.categoryId, this.key = ''});

  final YearMonth month;
  final String? categoryId;

  /// Tells two taps on the same link apart (the link's nonce).
  final String key;

  bool get uncategorized => categoryId == null;

  static ActivityRequest? fromQuery(Map<String, String> q) {
    final filter = q['filter'];
    final category = q['category'];
    final isCategory = filter == 'category' && (category ?? '').isNotEmpty;
    if (filter != 'uncategorized' && !isCategory) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(q['month'] ?? '');
    if (m == null) return null;
    final month = int.parse(m.group(2)!);
    if (month < 1 || month > 12) return null;
    return ActivityRequest(
      month: YearMonth(int.parse(m.group(1)!), month),
      categoryId: isCategory ? category : null,
      key: '$filter|$category|${q['month']}|${q['t']}',
    );
  }
}

class ActivityRequestController extends Notifier<ActivityRequest?> {
  @override
  ActivityRequest? build() => null;

  void set(ActivityRequest request) => state = request;
}

/// The last Activity link opened. Activity's filter follows it, so a feature
/// can ask for a filtered Activity without importing it (TR-ARC-04).
final activityRequestProvider =
    NotifierProvider<ActivityRequestController, ActivityRequest?>(
      ActivityRequestController.new,
    );

/// Opens the Activity link [location] with its filter set first, so Activity's
/// first frame already shows the filtered payments.
void goActivity(BuildContext context, WidgetRef ref, String location) {
  final request = ActivityRequest.fromQuery(
    Uri.parse(location).queryParameters,
  );
  if (request != null) ref.read(activityRequestProvider.notifier).set(request);
  context.go(location);
}
