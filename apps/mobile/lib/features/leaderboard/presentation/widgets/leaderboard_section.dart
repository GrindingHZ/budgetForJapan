import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../domain/entities/leaderboard.dart';
import '../providers/leaderboard_providers.dart';
import '../providers/leaderboard_view_model.dart';

/// The group leaderboard (section 8, ui-direction Group): month picker,
/// horizontally scrolling tabs from the response, rank, name and total;
/// unranked members greyed at the bottom; my row highlighted.
class LeaderboardSection extends ConsumerStatefulWidget {
  const LeaderboardSection({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<LeaderboardSection> createState() => _LeaderboardSectionState();
}

class _LeaderboardSectionState extends ConsumerState<LeaderboardSection> {
  String? _month;
  String _tab = LeaderboardTab.totalId;

  /// The tabs of the last answer, kept while another page loads.
  List<LeaderboardTab> _tabs = const [];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final months = ref.watch(leaderboardMonthsProvider);
    final month = _month ?? months.first.wire;
    final query = (widget.groupId, month, _tab);
    final board = ref.watch(leaderboardProvider(query));
    final value = board.value;
    if (value != null) _tabs = LeaderboardViewModel.tabs(value);

    return Card(
      key: const Key('leaderboard'),
      margin: const EdgeInsets.symmetric(
        horizontal: BoLuiSpace.m,
        vertical: BoLuiSpace.s,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: BoLuiSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.leaderboardTitle, style: BoLuiType.title),
                  DropdownButton<String>(
                    key: const Key('leaderboard-month'),
                    value: month,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    onChanged: (v) {
                      if (v != null) setState(() => _month = v);
                    },
                    items: [
                      for (final m in months)
                        DropdownMenuItem(
                          key: Key('leaderboard-month-${m.wire}'),
                          value: m.wire,
                          child: Text(
                            m.isCurrent
                                ? l.leaderboardSoFar(MonthNav.label(m.month))
                                : MonthNav.label(m.month),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_tabs.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  key: const Key('leaderboard-tabs'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
                  children: [
                    for (final t in _tabs)
                      Padding(
                        padding: const EdgeInsets.only(right: BoLuiSpace.s),
                        child: ChoiceChip(
                          key: Key('leaderboard-tab-${t.id}'),
                          label: Text(t.name),
                          selected: t.id == _tab,
                          avatar: t.colorHex == null
                              ? null
                              : CircleAvatar(
                                  radius: 5,
                                  backgroundColor: colorFromHex(t.colorHex!),
                                ),
                          onSelected: (_) => setState(() => _tab = t.id),
                        ),
                      ),
                  ],
                ),
              ),
            switch (board) {
              AsyncData(:final value) => _Rows(board: value),
              AsyncError(:final error) => Padding(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        SocialErrors.text(l, error),
                        style: BoLuiType.body.copyWith(color: c.muted),
                      ),
                    ),
                    TextButton(
                      key: const Key('leaderboard-retry'),
                      onPressed: () =>
                          ref.invalidate(leaderboardProvider(query)),
                      child: Text(l.socialRetry),
                    ),
                  ],
                ),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(BoLuiSpace.l),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final rows = LeaderboardViewModel.rows(board);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (board.isCurrentMonth)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              0,
              BoLuiSpace.m,
              BoLuiSpace.xs,
            ),
            child: Text(
              l.leaderboardSoFarHint,
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
          ),
        for (final r in rows) _RowTile(row: r),
      ],
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.row});

  final LeaderboardRow row;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final r = row;
    final ink = r.ranked ? c.ink : c.muted;
    return Container(
      key: Key('lb-row-${r.userId}'),
      color: r.isMe ? c.primary.withValues(alpha: 0.10) : null,
      padding: const EdgeInsets.symmetric(
        horizontal: BoLuiSpace.m,
        vertical: BoLuiSpace.s,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              r.rankLabel,
              key: Key('lb-rank-${r.userId}'),
              style: BoLuiType.title.copyWith(
                color: ink,
                fontFeatures: BoLuiType.tabular,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.isMe ? l.groupYou(r.name) : r.name,
                  style: BoLuiType.body.copyWith(
                    color: ink,
                    fontWeight: r.isMe ? FontWeight.w700 : null,
                  ),
                ),
                if (!r.ranked)
                  Text(
                    l.leaderboardNoPayments,
                    style: BoLuiType.caption.copyWith(color: c.muted),
                  ),
              ],
            ),
          ),
          if (r.ranked)
            Text(
              Money.rm(r.total),
              key: Key('lb-total-${r.userId}'),
              style: BoLuiType.body.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
                fontFeatures: BoLuiType.tabular,
              ),
            ),
        ],
      ),
    );
  }
}
