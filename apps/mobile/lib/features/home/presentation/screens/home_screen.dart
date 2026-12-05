import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/di/slots.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/add_payment_button.dart';
import '../../../../core/widgets/payment_row.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/home_providers.dart';
import '../widgets/spend_header.dart';
import '../widgets/tracking_pill.dart';

/// Home (spec 10.1), "Am I OK this month?": search and Add payment, tracking
/// status, what is left to spend (or what was spent) with its chart, this
/// month's 50/30/20 (a slot the budget feature fills), the monthly summary
/// promo and the latest payments. Payments to check live in the navigation
/// island, so Home has no banner or pinned Check for them.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final status = ref.watch(trackingStatusProvider).value;
    final latest = ref.watch(latestPaymentsProvider);
    final categories = ref.watch(categoryMapProvider);
    final planCard = ref.watch(homePlanCardSlotProvider);
    final insightCard = ref.watch(homeInsightSlotProvider);
    final feed = ref.watch(homeFeedSlotProvider);
    final updateBanner = ref.watch(homeUpdateBannerSlotProvider);
    final now = ref.watch(clockProvider).now();
    final noPayments = latest.value?.isEmpty ?? false;

    const gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: TopSearchBar(
        hint: l.searchHint,
        onSearch: () {
          ref.read(activitySearchFocusProvider.notifier).request();
          context.go(Routes.activity);
        },
        leading: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s12, 0, AppSpace.s12, 0),
          child: Semantics(
            label: l.appTitle,
            child: BoLuiMark(size: 28, color: c.fgPrimary),
          ),
        ),
        // Most payments arrive by themselves; a typed one (cash) is an
        // occasional action, so it sits with search rather than pinned.
        actions: const [
          Padding(
            padding: EdgeInsets.only(
              right: AddPaymentButton.endInset - TopSearchBar.actionsEndPadding,
            ),
            child: AddPaymentButton(key: Key('home-add-payment')),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(trackingStatusProvider);
          if (ref.read(onlineFeaturesEnabledProvider)) {
            await ref.read(syncSchedulerProvider).requestNow();
          }
        },
        child: ListView(
          padding: const EdgeInsets.only(
            top: AppSpace.s8,
            bottom: AppSpace.s24,
          ),
          children: [
            if (updateBanner != null)
              Padding(padding: gutter, child: updateBanner(context)),
            if (status != null) ...[
              Padding(
                padding: gutter,
                child: TrackingPill(
                  status: status,
                  onFix: () => context.pushOnce(Routes.troubleshooting),
                ),
              ),
              const SizedBox(height: AppSpace.s16),
            ],
            // Before the first payment the empty state says it all.
            if (!noPayments) ...[
              const SpendHeader(),
              const SizedBox(height: AppSpace.s16),
            ],
            if (!noPayments) ...[
              ?planCard?.call(context),
              ?insightCard?.call(context),
            ],
            ...latest.when(
              loading: () => const [SizedBox(height: AppSpace.s80)],
              error: (_, _) => [
                Padding(
                  padding: gutter,
                  child: Text(
                    l.loadFailed,
                    style: AppText.body.copyWith(color: c.fgMuted),
                  ),
                ),
              ],
              data: (payments) => payments.isEmpty
                  ? [
                      EmptyState(
                        key: const Key('home-empty'),
                        illustration: BoLuiIllustration.spending,
                        title: l.homeEmptyTitle,
                        body: l.noPaymentsYet,
                        actionLabel: l.addPayment,
                        onAction: () => context.pushOnce(Routes.addPayment),
                      ),
                    ]
                  : [
                      SectionHeader(
                        title: l.latestPayments,
                        actionLabel: l.seeAll,
                        onAction: () => context.go(Routes.activity),
                      ),
                      for (final p in payments)
                        PaymentRow(
                          payment: p,
                          category: categories[p.categoryId],
                          now: now,
                          onTap: () => context.pushOnce(Routes.payment(p.id)),
                        ),
                    ],
            ),
            ?feed?.call(context),
          ],
        ),
      ),
    );
  }
}
