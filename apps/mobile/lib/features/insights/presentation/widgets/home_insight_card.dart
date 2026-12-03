import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/insights_providers.dart';

const _dismissedKey = 'home.insightDismissed';

/// The month (`YYYY-MM`) whose Home teaser was closed.
final _dismissedInsightProvider = FutureProvider<String?>(
  (ref) => ref.watch(prefsProvider).getString(_dismissedKey),
);

/// Home: "Your October summary is ready" once last month's insight exists,
/// until it is closed.
class HomeInsightCard extends ConsumerWidget {
  const HomeInsightCard({super.key});

  static final _monthName = DateFormat('MMMM', 'en_US');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final newest = ref.watch(insightsListProvider).value?.items.firstOrNull;
    final dismissed = ref.watch(_dismissedInsightProvider);
    final last = ref.watch(calendarMonthProvider).plusMonths(-1);
    if (newest == null || !dismissed.hasValue) return const SizedBox.shrink();
    if (newest.month != '$last' || dismissed.value == newest.month) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s16,
        AppSpace.gutter,
        0,
      ),
      child: PromoCard(
        key: const Key('home-insight'),
        media: const IconCircle.primary(PhosphorIconsRegular.sparkle),
        title: l.homeInsightTitle(
          _monthName.format(DateTime.utc(last.year, last.month)),
        ),
        body: l.homeInsightBody,
        actionLabel: l.homeInsightAction,
        onAction: () => context.pushOnce(Routes.insightMonth(newest.month)),
        onDismiss: () async {
          await ref.read(prefsProvider).setString(_dismissedKey, newest.month);
          ref.invalidate(_dismissedInsightProvider);
        },
      ),
    );
  }
}
