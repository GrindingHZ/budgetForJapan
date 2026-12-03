import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/payment_row.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/usecases/filter_payments.dart';
import '../providers/activity_controller.dart';

/// Activity (spec 10.1): month or all payments, search, category filter.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final state = ref.watch(activityControllerProvider);
    final controller = ref.read(activityControllerProvider.notifier);
    final shown = ref.watch(activityShownProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final byId = {for (final cat in categories) cat.id: cat};
    final now = ref.watch(clockProvider).now();
    final canNext = MonthNav.next(state.month, state.currentMonth) != null;

    return Scaffold(
      appBar: AppBar(title: Text(l.activityTitle)),
      floatingActionButton: FloatingActionButton(
        key: const Key('activity-add'),
        tooltip: l.addPayment,
        onPressed: () => context.pushOnce(Routes.addPayment),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
            child: Row(
              children: [
                SegmentedButton<bool>(
                  key: const Key('activity-scope'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: false, label: Text(l.activityMonth)),
                    ButtonSegment(value: true, label: Text(l.activityAll)),
                  ],
                  selected: {state.allTime},
                  onSelectionChanged: (s) => controller.setAllTime(s.first),
                ),
                if (!state.allTime) ...[
                  const Spacer(),
                  IconButton(
                    key: const Key('month-prev'),
                    icon: const Icon(Icons.chevron_left),
                    onPressed: controller.previousMonth,
                  ),
                  Flexible(
                    child: Text(
                      MonthNav.label(state.month),
                      style: BoLuiType.label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    key: const Key('month-next'),
                    icon: const Icon(Icons.chevron_right),
                    onPressed: canNext ? controller.nextMonth : null,
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.s,
              BoLuiSpace.m,
              0,
            ),
            child: const _SearchField(),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: BoLuiSpace.m,
                vertical: BoLuiSpace.s,
              ),
              children: [
                _FilterChip(
                  label: l.allCategoriesLabel,
                  selected:
                      state.filter.categoryId == null &&
                      !state.filter.uncategorized,
                  onTap: () => controller.setCategory(null),
                ),
                for (final cat in categories)
                  if (!cat.archived)
                    _FilterChip(
                      key: Key('filter-${cat.id}'),
                      label: cat.name,
                      category: cat,
                      selected: state.filter.categoryId == cat.id,
                      onTap: () => controller.setCategory(cat.id),
                    ),
                _FilterChip(
                  key: const Key('filter-uncategorized'),
                  label: l.uncategorized,
                  selected: state.filter.uncategorized,
                  onTap: () =>
                      controller.setCategory(null, uncategorized: true),
                ),
              ],
            ),
          ),
          Expanded(
            child: shown.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(child: Text(l.loadFailed)),
              data: (payments) {
                if (payments.isEmpty) {
                  return Center(
                    child: Text(
                      state.filter.isEmpty ? l.noPaymentsYet : l.noResults,
                      textAlign: TextAlign.center,
                      style: BoLuiType.body.copyWith(color: c.muted),
                    ),
                  );
                }
                final totals = totalsOf(payments);
                return ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BoLuiSpace.m,
                        vertical: BoLuiSpace.s,
                      ),
                      child: Text(
                        '${l.spentTotal(Money.rm(totals.spent))} · '
                        '${l.receivedTotal(Money.rm(totals.received))}',
                        key: const Key('activity-totals'),
                        style: BoLuiType.label.copyWith(color: c.muted),
                      ),
                    ),
                    for (final p in payments)
                      PaymentRow(
                        payment: p,
                        category: byId[p.categoryId],
                        now: now,
                        onTap: () => context.pushOnce(Routes.payment(p.id)),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The search box. It follows the filter, so a link that resets the filter
/// (Plan → Categorise) also clears the text left in the box.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  late final _text = TextEditingController(
    text: ref.read(activityControllerProvider).filter.query,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(activityControllerProvider.select((s) => s.filter.query), (
      _,
      q,
    ) {
      if (_text.text != q) _text.text = q;
    });
    return TextField(
      key: const Key('activity-search'),
      controller: _text,
      decoration: InputDecoration(
        hintText: context.l10n.searchHint,
        prefixIcon: const Icon(Icons.search),
        isDense: true,
      ),
      onChanged: ref.read(activityControllerProvider.notifier).setQuery,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.category,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Category? category;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: BoLuiSpace.s),
    child: FilterChip(
      avatar: category == null ? null : CategoryDot(category: category),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    ),
  );
}
