import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/slots.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/payment_row.dart';
import '../providers/home_providers.dart';
import '../widgets/tracking_pill.dart';

/// Home (spec 10.1): tracking status, waiting count, this month's 50/30/20 card
/// (a slot the budget feature fills) and the latest payments.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final status = ref.watch(trackingStatusProvider).value;
    final waiting = ref.watch(waitingCountProvider).value ?? 0;
    final latest = ref.watch(latestPaymentsProvider);
    final categories = ref.watch(categoryMapProvider);
    final planCard = ref.watch(homePlanCardSlotProvider);
    final updateBanner = ref.watch(homeUpdateBannerSlotProvider);
    final now = ref.watch(clockProvider).now();

    return Scaffold(
      appBar: AppBar(title: Text(l.appTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('home-add-payment'),
        onPressed: () => context.pushOnce(Routes.addPayment),
        icon: const Icon(Icons.add),
        label: Text(l.addPayment),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(trackingStatusProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BoLuiSpace.m,
            BoLuiSpace.s,
            BoLuiSpace.m,
            96,
          ),
          children: [
            ?updateBanner?.call(context),
            Align(
              alignment: Alignment.centerLeft,
              child: TrackingPill(
                status: status,
                onFix: () => context.pushOnce(Routes.troubleshooting),
              ),
            ),
            const SizedBox(height: BoLuiSpace.m),
            if (waiting > 0) ...[
              _WaitingCard(
                count: waiting,
                onTap: () => context.pushOnce(Routes.checkPayments),
              ),
              const SizedBox(height: BoLuiSpace.m),
            ],
            if (planCard != null) ...[
              planCard(context),
              const SizedBox(height: BoLuiSpace.m),
            ],
            Row(
              children: [
                Expanded(child: Text(l.latestPayments, style: BoLuiType.title)),
                TextButton(
                  onPressed: () => context.go(Routes.activity),
                  child: Text(l.seeAll),
                ),
              ],
            ),
            latest.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(BoLuiSpace.l),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Text(l.loadFailed),
              data: (payments) => payments.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: BoLuiSpace.l,
                      ),
                      child: Text(
                        l.noPaymentsYet,
                        style: BoLuiType.body.copyWith(color: c.muted),
                      ),
                    )
                  : Card(
                      child: Column(
                        children: [
                          for (final p in payments)
                            PaymentRow(
                              payment: p,
                              category: categories[p.categoryId],
                              now: now,
                              onTap: () =>
                                  context.pushOnce(Routes.payment(p.id)),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The big "N payments to check" card in accent (ui-direction.md).
class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return Material(
      color: c.accent,
      borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
      child: InkWell(
        key: const Key('waiting-card'),
        borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BoLuiSpace.l - 4),
          child: Row(
            children: [
              Icon(Icons.swipe, color: c.onAccent),
              const SizedBox(width: BoLuiSpace.m),
              Expanded(
                child: Text(
                  context.l10n.waitingCount(count),
                  style: BoLuiType.title.copyWith(color: c.onAccent),
                ),
              ),
              Icon(Icons.chevron_right, color: c.onAccent),
            ],
          ),
        ),
      ),
    );
  }
}
