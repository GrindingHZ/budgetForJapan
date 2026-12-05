import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/widgets/month_picker.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/add_payment_button.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/payment_row.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/payment.dart';
import '../../domain/usecases/filter_payments.dart';
import '../providers/activity_controller.dart';
import '../widgets/activity_daily_chart.dart';
import '../widgets/filter_pill.dart';
import '../../../../core/utils/focus.dart';

/// Activity (spec 10.1): month or all payments, search, category filter,
/// grouped by day.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final state = ref.watch(activityControllerProvider);
    // New results start at the top.
    ref.listen(
      activityControllerProvider.select((s) => (s.month, s.allTime, s.filter)),
      (before, after) {
        if (before == after) return;
        final scroll = PrimaryScrollController.maybeOf(context);
        if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
      },
    );
    // Kept warm so the month picker opens with every month at once.
    ref.watch(monthsWithPaymentsProvider);
    final controller = ref.read(activityControllerProvider.notifier);
    final shown = ref.watch(activityShownProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final byId = {for (final cat in categories) cat.id: cat};
    final now = ref.watch(clockProvider).now();
    final canNext = MonthNav.next(state.month, state.currentMonth) != null;

    final controls = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter - AppSpace.s4,
          AppSpace.s16,
          AppSpace.gutter,
          0,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SegmentedTabs<bool>(
            key: const Key('activity-scope'),
            segments: {false: l.activityMonth, true: l.activityAll},
            selected: state.allTime,
            onChanged: controller.setAllTime,
          ),
        ),
      ),
      SizedBox(
        height: AppSize.controlCompact + AppSpace.s24,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: AppSpace.s12,
          ),
          children: [
            FilterPill(
              label: l.allCategoriesLabel,
              selected:
                  state.filter.categoryId == null &&
                  !state.filter.uncategorized,
              onTap: () => controller.setCategory(null),
            ),
            for (final cat in categories)
              if (!cat.archived)
                FilterPill(
                  key: Key('filter-${cat.id}'),
                  label: cat.name,
                  leading: CategoryDot(category: cat),
                  selected: state.filter.categoryId == cat.id,
                  onTap: () => controller.setCategory(cat.id),
                ),
            FilterPill(
              key: const Key('filter-uncategorized'),
              label: l.uncategorized,
              leading: const CategoryDot(),
              selected: state.filter.uncategorized,
              onTap: () => controller.setCategory(null, uncategorized: true),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.s12,
          AppSpace.gutter - AppSpace.s4,
          0,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: state.allTime
                    ? Text(
                        l.activityAllTime,
                        style: AppText.title3.copyWith(color: c.fg),
                      )
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: MonthPickerButton(
                          key: const Key('activity-month'),
                          label: state.month == state.currentMonth
                              ? l.monthToNow(DateLabels.monthStart(state.month))
                              : DateLabels.monthName(
                                  state.month,
                                  now: ref.watch(clockProvider).now(),
                                ),
                          style: AppText.title3.copyWith(color: c.fg),
                          onTap: () async {
                            final months =
                                ref.read(monthsWithPaymentsProvider).value ??
                                [state.currentMonth];
                            final m = await pickMonth(
                              context,
                              months: months,
                              selected: state.month,
                            );
                            if (m != null) controller.selectMonth(m);
                          },
                        ),
                      ),
              ),
            ),
            if (!state.allTime) ...[
              _MonthButton(
                key: const Key('month-prev'),
                tooltip: l.activityPreviousMonth,
                icon: PhosphorIconsBold.caretLeft,
                onPressed: controller.previousMonth,
              ),
              _MonthButton(
                key: const Key('month-next'),
                tooltip: l.activityNextMonth,
                icon: PhosphorIconsBold.caretRight,
                onPressed: canNext ? controller.nextMonth : null,
              ),
            ],
          ],
        ),
      ),
    ];

    final body = shown.when<List<Widget>>(
      loading: () => const [
        SkeletonListCell(),
        SkeletonListCell(),
        SkeletonListCell(),
      ],
      error: (_, _) => [
        EmptyState(
          illustration: BoLuiIllustration.error,
          title: l.activityLoadFailedTitle,
          body: l.loadFailed,
        ),
      ],
      data: (payments) {
        if (payments.isEmpty) {
          return [
            state.filter.isEmpty
                ? EmptyState(
                    key: const Key('activity-empty'),
                    illustration: BoLuiIllustration.history,
                    title: l.activityEmptyTitle,
                    body: l.activityEmptyBody,
                    actionLabel: l.addPayment,
                    onAction: () => context.pushOnce(Routes.addPayment),
                  )
                : EmptyState(
                    key: const Key('activity-no-results'),
                    icon: PhosphorIconsRegular.magnifyingGlass,
                    title: l.noResults,
                    body: l.activityNoResultsBody,
                    actionLabel: l.activityClearFilters,
                    onAction: controller.clearFilter,
                  ),
          ];
        }
        final totals = totalsOf(payments);
        final current = state.month == state.currentMonth;
        return [
          _Totals(spent: totals.spent, received: totals.received),
          if (!state.allTime)
            ActivityDailyChart(
              month: state.month,
              spentByDay: dailySpent(payments, state.month),
              today: current ? Myt.wall(now).day : null,
            ),
          for (final (day, list) in _byDay(payments))
            ..._day(context, _dayLabel(l, day, now), list, byId, now),
        ];
      },
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Home's top row geometry, so the + does not move between tabs.
            SizedBox(
              height: TopSearchBar.height,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: AppSpace.gutter,
                  right: AddPaymentButton.endInset,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l.activityTitle,
                          style: AppText.title1.copyWith(color: c.fg),
                        ),
                      ),
                    ),
                    const AddPaymentButton(key: Key('activity-add')),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: _SearchField(),
            ),
            Expanded(
              // Pull to sync, when signed in.
              child: RefreshIndicator(
                notificationPredicate: ref.watch(onlineFeaturesEnabledProvider)
                    ? defaultScrollNotificationPredicate
                    : (_) => false,
                onRefresh: () async {
                  await ref.read(syncSchedulerProvider).requestNow();
                },
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: AppSpace.s32),
                  children: [...controls, ...body],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A day: its header with the day's spending on the right, then its rows.
  static List<Widget> _day(
    BuildContext context,
    String label,
    List<Payment> list,
    Map<String, Category> byId,
    DateTime now,
  ) {
    final c = context.colors;
    final t = totalsOf(list);
    final total = t.spent > Decimal.zero
        ? (Money.rm(t.spent), c.fgMuted)
        : t.received > Decimal.zero
        ? (Money.signed(t.received, received: true), c.fgPositive)
        : null;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.s24,
          AppSpace.gutter,
          AppSpace.s4,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  label,
                  style: AppText.headline.copyWith(color: c.fg),
                ),
              ),
            ),
            if (total != null)
              Text(
                total.$1,
                style: AppText.money(AppText.label1).copyWith(color: total.$2),
              ),
          ],
        ),
      ),
      for (final p in list)
        PaymentRow(
          payment: p,
          category: byId[p.categoryId],
          now: now,
          timeOnly: true,
          onTap: () => context.pushOnce(Routes.payment(p.id)),
        ),
    ];
  }

  static final _dayFormat = DateFormat('EEE, d MMM', 'en_US');
  static final _dayYearFormat = DateFormat('EEE, d MMM yyyy', 'en_US');

  /// Payments (newest first) in runs of the same MYT day.
  static List<(DateTime, List<Payment>)> _byDay(List<Payment> payments) {
    final out = <(DateTime, List<Payment>)>[];
    for (final p in payments) {
      final w = Myt.wallOfMs(p.paidAt);
      final day = DateTime.utc(w.year, w.month, w.day);
      if (out.isNotEmpty && out.last.$1 == day) {
        out.last.$2.add(p);
      } else {
        out.add((day, [p]));
      }
    }
    return out;
  }

  static String _dayLabel(AppLocalizations l, DateTime day, DateTime now) {
    final n = Myt.wall(now);
    final today = DateTime.utc(n.year, n.month, n.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return l.activityToday;
    if (diff == 1) return l.activityYesterday;
    return (day.year == today.year ? _dayFormat : _dayYearFormat).format(day);
  }
}

/// A grey round month step that stays a faded circle when it cannot step.
class _MonthButton extends StatelessWidget {
  const _MonthButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: c.bgSecondary,
        foregroundColor: c.fg,
        disabledBackgroundColor: c.bgSecondary.withValues(alpha: 0.5),
        disabledForegroundColor: c.fgMuted.withValues(alpha: 0.5),
        fixedSize: const Size.square(AppSize.controlCompact),
        minimumSize: const Size.square(AppSize.controlCompact),
      ),
      iconSize: AppSize.iconS,
      icon: Icon(icon),
    );
  }
}

/// Spent and received of what is shown, side by side.
class _Totals extends StatelessWidget {
  const _Totals({required this.spent, required this.received});

  final Decimal spent;
  final Decimal received;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    Widget stat(String label, String amount, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.label2.copyWith(color: c.fgMuted)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: AppText.money(AppText.title2).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
    return Padding(
      key: const Key('activity-totals'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s8,
        AppSpace.gutter,
        AppSpace.s8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          stat(l.spent, Money.rm(spent), c.fg),
          const SizedBox(width: AppSpace.s16),
          // Nothing received stays neutral: no sign, no green.
          stat(
            l.received,
            Money.signed(received, received: received > Decimal.zero),
            received > Decimal.zero ? c.fgPositive : c.fg,
          ),
        ],
      ),
    );
  }
}

/// The grey search pill. It follows the filter, so a link that resets the
/// filter (Plan → Categorise) also clears the text left in the box.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField>
    with WidgetsBindingObserver {
  late final _text = TextEditingController(
    text: ref.read(activityControllerProvider).filter.query,
  );
  final _focus = FocusNode();
  bool _keyboardUp = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(() => setState(() {}));
  }

  /// The keyboard went down (Android Back): the search is done, so the next
  /// Back leaves Activity.
  @override
  void didChangeMetrics() {
    final up = View.of(context).viewInsets.bottom > 0;
    if (_keyboardUp && !up) _focus.unfocus();
    _keyboardUp = up;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The tab shows (its ticker turns on): Home may have asked for focus.
    if (TickerMode.valuesOf(context).enabled) _takeFocusSoon();
  }

  /// Opened from Home's search pill: start typing at once. Waits a frame,
  /// since a hidden tab cannot take focus.
  void _takeFocusSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(activitySearchFocusProvider)) return;
      if (!TickerMode.valuesOf(context).enabled) return;
      ref.read(activitySearchFocusProvider.notifier).done();
      _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final setQuery = ref.read(activityControllerProvider.notifier).setQuery;
    ref.listen(activitySearchFocusProvider, (_, requested) {
      if (requested) _takeFocusSoon();
    });
    ref.listen(activityControllerProvider.select((s) => s.filter.query), (
      _,
      q,
    ) {
      if (_text.text != q) _text.text = q;
    });
    const pill = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
      borderSide: BorderSide.none,
    );
    final field = TextField(
      onTapOutside: unfocusOnTapOutside,
      key: const Key('activity-search'),
      controller: _text,
      focusNode: _focus,
      style: AppText.body.copyWith(color: c.fg),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: context.l10n.searchHint,
        hintStyle: AppText.body.copyWith(color: c.fgMuted),
        filled: true,
        fillColor: c.bgAlternate,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        border: pill,
        enabledBorder: pill,
        focusedBorder: pill,
        prefixIcon: Icon(
          PhosphorIconsRegular.magnifyingGlass,
          size: AppSize.iconS + 4,
          color: c.fgMuted,
        ),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, v, _) => v.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: context.l10n.activityClearSearch,
                  icon: Icon(
                    PhosphorIconsFill.xCircle,
                    size: AppSize.iconS + 4,
                    color: c.fgMuted,
                  ),
                  onPressed: () {
                    _text.clear();
                    setQuery('');
                  },
                ),
        ),
      ),
      onChanged: setQuery,
    );
    // Back while searching closes the search before leaving Activity.
    return PopScope(
      canPop: !_focus.hasFocus,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _focus.unfocus();
      },
      child: field,
    );
  }
}
