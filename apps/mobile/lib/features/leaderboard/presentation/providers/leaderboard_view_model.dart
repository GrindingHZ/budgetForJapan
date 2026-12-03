import 'package:decimal/decimal.dart';

import '../../../../core/utils/periods.dart';
import '../../domain/entities/leaderboard.dart';

/// One row of the leaderboard list.
class LeaderboardRow {
  const LeaderboardRow({
    required this.userId,
    required this.name,
    required this.username,
    required this.rankLabel,
    required this.total,
    required this.ranked,
    required this.isMe,
    this.avatarUrl,
  });

  final String userId;
  final String name;
  final String username;

  /// The member's profile photo link, null for initials.
  final String? avatarUrl;

  /// "1", "1", "3" for ranked rows (BR-LB-03); empty for unranked ones.
  final String rankLabel;
  final Decimal total;

  /// False: greyed at the bottom, "No payments yet this month" (BR-LB-04).
  final bool ranked;

  /// The caller's own row is highlighted.
  final bool isMe;
}

/// Where I stand against my neighbour on the board.
enum GapKind {
  /// Ranked below [LeaderboardGap.name] (who spent less) by the amount.
  behind,

  /// First, ahead of the next one by the amount.
  ahead,

  /// Same total as [LeaderboardGap.name].
  level,
}

class LeaderboardGap {
  const LeaderboardGap(this.kind, this.amount, this.name);

  final GapKind kind;
  final Decimal amount;
  final String name;
}

/// A month the picker offers.
class LeaderboardMonth {
  const LeaderboardMonth(this.month, {required this.isCurrent});

  final YearMonth month;

  /// BR-LB-01: "so far".
  final bool isCurrent;

  /// `YYYY-MM` for the API.
  String get wire => month.toString();
}

/// Pure presentation mapping of the leaderboard (section 8). No I/O.
abstract final class LeaderboardViewModel {
  /// How many past months the picker offers (BR-LB-01: past months stay).
  static const pastMonths = 11;

  /// Ranked rows first in rank order (ties by display name, BR-LB-03), then
  /// unranked rows by display name (BR-LB-04).
  static List<LeaderboardRow> rows(Leaderboard board) {
    final ranked =
        board.entries.where((e) => e.ranked && e.rank != null).toList()
          ..sort((a, b) {
            final r = a.rank!.compareTo(b.rank!);
            return r != 0 ? r : _byName(a, b);
          });
    final unranked =
        board.entries.where((e) => !e.ranked || e.rank == null).toList()
          ..sort(_byName);
    return [
      for (final e in ranked) _row(e, '${e.rank}'),
      for (final e in unranked) _row(e, ''),
    ];
  }

  static int _byName(LeaderboardEntry a, LeaderboardEntry b) {
    final n = a.user.name.toLowerCase().compareTo(b.user.name.toLowerCase());
    return n != 0 ? n : a.user.username.compareTo(b.user.username);
  }

  static LeaderboardRow _row(LeaderboardEntry e, String rank) => LeaderboardRow(
    userId: e.user.id,
    name: e.user.name,
    username: e.user.username,
    avatarUrl: e.user.avatarUrl,
    rankLabel: rank,
    total: e.total,
    ranked: rank.isNotEmpty,
    isMe: e.isMe,
  );

  /// My gap to the person ranked just above me (lowest spending ranks first,
  /// BR-LB-03), or when I lead, to the one just below. Null when I am
  /// unranked or the only one ranked.
  static LeaderboardGap? gap(List<LeaderboardRow> rows) {
    final ranked = rows.where((r) => r.ranked).toList();
    final i = ranked.indexWhere((r) => r.isMe);
    if (i < 0 || ranked.length < 2) return null;
    final me = ranked[i];
    final other = ranked[i == 0 ? 1 : i - 1];
    final diff = (me.total - other.total).abs();
    if (diff == Decimal.zero) {
      return LeaderboardGap(GapKind.level, diff, other.name);
    }
    return LeaderboardGap(
      i == 0 ? GapKind.ahead : GapKind.behind,
      diff,
      other.name,
    );
  }

  /// The months of the picker, newest first: the current MYT month ("so
  /// far"), then up to [pastMonths] past months, none before the MYT month
  /// of [since] (when the group was made).
  static List<LeaderboardMonth> months(DateTime now, {DateTime? since}) {
    final current = YearMonth.ofInstant(now);
    final first = since == null ? null : YearMonth.ofInstant(since);
    return [
      LeaderboardMonth(current, isCurrent: true),
      for (var i = 1; i <= pastMonths; i++)
        if (first == null || current.plusMonths(-i).compareTo(first) >= 0)
          LeaderboardMonth(current.plusMonths(-i), isCurrent: false),
    ];
  }

  /// The tabs of the response, Total first.
  static List<LeaderboardTab> tabs(Leaderboard board) {
    final tabs = [...board.tabs];
    final i = tabs.indexWhere((t) => t.id == LeaderboardTab.totalId);
    if (i > 0) tabs.insert(0, tabs.removeAt(i));
    return tabs;
  }
}
