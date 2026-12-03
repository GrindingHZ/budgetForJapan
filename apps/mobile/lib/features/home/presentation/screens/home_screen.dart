import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/slots.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/payment_row.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/home_providers.dart';
import '../widgets/spend_header.dart';
import '../widgets/tracking_pill.dart';

/// Home (spec 10.1): search, tracking status, what was spent with its chart,
/// the payments to check, this month's 50/30/20 (a slot the budget feature
/// fills), the monthly summary teaser and the latest payments. Add payment and
/// Check payments stay pinned at the bottom.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final status = ref.watch(trackingStatusProvider).value;
    final waiting = ref.watch(waitingCountProvider).value ?? 0;
    final latest = ref.watch(latestPaymentsProvider);
    final categories = ref.watch(categoryMapProvider);
    final planCard = ref.watch(homePlanCardSlotProvider);
    final insightCard = ref.watch(homeInsightSlotProvider);
    final updateBanner = ref.watch(homeUpdateBannerSlotProvider);
    final now = ref.watch(clockProvider).now();
    final noPayments = latest.value?.isEmpty ?? false;

    const gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: TopSearchBar(
        hint: l.searchHint,
        onSearch: () => context.go(Routes.activity),
        leading: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s12, 0, AppSpace.s12, 0),
          child: Semantics(
            label: l.appTitle,
            child: BoLuiMark(size: 28, color: c.fgPrimary),
          ),
        ),
      ),
      bottomNavigationBar: Material(
        color: c.bg,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s8,
            AppSpace.gutter,
            AppSpace.s12,
          ),
          child: ButtonPair(
            primary: PrimaryButton(
              key: const Key('home-add-payment'),
              label: l.addPayment,
              onPressed: () => context.pushOnce(Routes.addPayment),
            ),
            secondary: SecondaryButton(
              key: const Key('home-check-payments'),
              label: l.homeCheck,
              onPressed: () => context.pushOnce(Routes.checkPayments),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(trackingStatusProvider),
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
            const SpendHeader(),
            const SizedBox(height: AppSpace.s16),
            if (waiting > 0)
              ListCell.navigation(
                key: const Key('waiting-card'),
                media: const IconCircle.primary(
                  PhosphorIconsRegular.handSwipeRight,
                ),
                title: l.waitingCount(waiting),
                description: l.homeWaitingBody,
                onTap: () => context.pushOnce(Routes.checkPayments),
              ),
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
                        icon: PhosphorIconsRegular.receipt,
                        title: l.homeEmptyTitle,
                        body: l.noPaymentsYet,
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
          ],
        ),
      ),
    );
  }
}
