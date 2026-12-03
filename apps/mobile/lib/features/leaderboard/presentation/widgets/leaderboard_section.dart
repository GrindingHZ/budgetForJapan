import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/entities/leaderboard.dart';
import '../providers/leaderboard_providers.dart';
import '../providers/leaderboard_view_model.dart';

/// The group leaderboard (section 8, ui-direction Group): month chips,
/// category tabs from the response, ranked cells (rank, avatar, name,
/// total); unranked members greyed at the bottom; my row on the primary
/// wash.
class LeaderboardSection extends ConsumerStatefulWidget {
  const LeaderboardSection({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<LeaderboardSection> createState() => _LeaderboardSectionState();
}

class _LeaderboardSectionState extends ConsumerState<LeaderboardSection> {
  static final _short = DateFormat('MMM', 'en_US');

  String? _month;
  String _tab = LeaderboardTab.totalId;

  /// The tabs of the last answer, kept while another page loads.
  List<LeaderboardTab> _tabs = const [];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final months = ref.watch(leaderboardMonthsProvider(widget.groupId));
    final month = _month ?? months.first.wire;
    final picked = months.firstWhere(
      (m) => m.wire == month,
      orElse: () => months.first,
    );
    final query = (widget.groupId, month, _tab);
    final board = ref.watch(leaderboardProvider(query));
    final value = board.value;
    if (value != null) _tabs = LeaderboardViewModel.tabs(value);
    final monthLabel = MonthNav.label(picked.month);

    return Column(
      key: const Key('leaderboard'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.leaderboardTitle),
        _MonthStrip(
          key: const Key('leaderboard-month'),
          months: {
            for (final m in months.reversed)
              m.wire: _short.format(DateTime.utc(m.month.year, m.month.month)),
          },
          selected: month,
          onChanged: (v) => setState(() => _month = v),
        ),
        if (_tabs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter - AppSpace.s4,
              AppSpace.s12,
              0,
              0,
            ),
            child: SegmentedTabs<String>(
              key: const Key('leaderboard-tabs'),
              segments: {for (final t in _tabs) t.id: t.name},
              selected: _tab,
              onChanged: (id) => setState(() => _tab = id),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s16,
            AppSpace.gutter,
            AppSpace.s8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                picked.isCurrent ? l.leaderboardSoFar(monthLabel) : monthLabel,
                style: AppText.label1.copyWith(color: c.fg),
              ),
              if (value?.isCurrentMonth ?? false)
                Text(
                  l.leaderboardSoFarHint,
                  style: AppText.label2.copyWith(color: c.fgMuted),
                ),
            ],
          ),
        ),
        switch (board) {
          AsyncData(:final value) => _Rows(board: value),
          AsyncValue(:final error?) => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: AppSpace.s8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    SocialErrors.text(l, error),
                    style: AppText.body.copyWith(color: c.fgMuted),
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                SecondaryButton(
                  key: const Key('leaderboard-retry'),
                  label: l.socialRetry,
                  compact: true,
                  expand: false,
                  onPressed: () => ref.invalidate(leaderboardProvider(query)),
                ),
              ],
            ),
          ),
          _ => const Column(
            children: [
              SkeletonListCell(),
              SkeletonListCell(),
              SkeletonListCell(),
            ],
          ),
        },
      ],
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    final rows = LeaderboardViewModel.rows(board);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final r in rows) _RowTile(row: r)],
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.row});

  final LeaderboardRow row;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final r = row;
    return ColoredBox(
      key: Key('lb-row-${r.userId}'),
      color: r.isMe ? c.bgPrimaryWash : Colors.transparent,
      child: ListCell(
        // Greyed: no payments this month (BR-LB-04).
        enabled: r.ranked,
        media: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: AppSpace.s24,
              child: Text(
                r.rankLabel,
                key: Key('lb-rank-${r.userId}'),
                style: AppText.money(
                  AppText.headline,
                ).copyWith(color: r.isMe ? c.fgPrimary : c.fg),
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            UserAvatar(name: r.name),
          ],
        ),
        title: r.isMe ? l.groupYou(r.name) : r.name,
        description: r.ranked ? '@${r.username}' : l.leaderboardNoPayments,
        end: r.ranked
            ? Text(
                Money.rm(r.total),
                key: Key('lb-total-${r.userId}'),
                style: AppText.money(
                  AppText.headline,
                ).copyWith(color: r.isMe ? c.fgPrimary : c.fg),
              )
            : null,
      ),
    );
  }
}

/// The month chips, oldest to newest. When they do not all fit, the strip
/// opens on the newest and shows only whole chips: its width is a multiple of
/// one chip, so nothing is cut at the edge until it is scrolled.
class _MonthStrip extends StatelessWidget {
  const _MonthStrip({
    super.key,
    required this.months,
    required this.selected,
    required this.onChanged,
  });

  /// `YYYY-MM` → "Sep", oldest first.
  final Map<String, String> months;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (final label in months.values) {
      final text = TextPainter(
        text: TextSpan(text: label, style: AppText.label1),
        textScaler: scaler,
        textDirection: Directionality.of(context),
      )..layout();
      if (text.width > widest) widest = text.width;
      text.dispose();
    }
    // The chip's own padding, then a gap.
    final slot = (widest + AppSpace.s24).ceilToDouble() + AppSpace.s4;
    Widget chip(String wire) => SizedBox(
      width: slot,
      child: Center(
        child: PeriodChips<String>(
          periods: {wire: months[wire]!},
          selected: selected,
          onChanged: onChanged,
        ),
      ),
    );
    const edge = AppSpace.gutter - AppSpace.s8;
    return LayoutBuilder(
      builder: (context, box) {
        final fit = ((box.maxWidth - edge * 2) / slot).floor();
        final wires = months.keys.toList();
        if (wires.length <= fit) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: edge),
            child: Row(children: [for (final w in wires) chip(w)]),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: edge),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: fit * slot,
              height: AppSpace.s40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                // Newest on the right, like a chart's period chips.
                reverse: true,
                itemExtent: slot,
                itemCount: wires.length,
                itemBuilder: (context, i) => chip(wires[wires.length - 1 - i]),
              ),
            ),
          ),
        );
      },
    );
  }
}
