import 'package:decimal/decimal.dart';

import '../../../../core/network/social_json.dart';
import '../../domain/entities/leaderboard.dart';

/// Wire model of GET /v1/groups/{id}/leaderboard (schema LeaderboardDto).
abstract final class LeaderboardDto {
  static const schema = 'LeaderboardDto';
  static const fields = [
    'groupId',
    'groupName',
    'month',
    'isCurrentMonth',
    'tab',
    'tabs',
    'entries',
  ];
  static const entrySchema = 'LeaderboardEntryDto';
  static const entryFields = ['user', 'rank', 'ranked', 'total', 'isMe'];
  static const tabSchema = 'LeaderboardTabDto';
  static const tabFields = ['id', 'name', 'colorHex'];

  static Leaderboard parse(Map<String, Object?> j) => Leaderboard(
    groupId: j['groupId']! as String,
    groupName: (j['groupName'] as String?) ?? '',
    month: j['month']! as String,
    isCurrentMonth: (j['isCurrentMonth'] as bool?) ?? false,
    tab: (j['tab'] as String?) ?? LeaderboardTab.totalId,
    tabs: [
      for (final t in (j['tabs'] as List?) ?? const [])
        LeaderboardTab(
          id: (t as Map)['id']! as String,
          name: t['name']! as String,
          colorHex: t['colorHex'] as String?,
        ),
    ],
    entries: [
      for (final e in (j['entries'] as List?) ?? const [])
        LeaderboardEntry(
          user: SocialJson.user((e as Map)['user']),
          rank: (e['rank'] as num?)?.toInt(),
          ranked: (e['ranked'] as bool?) ?? false,
          total: Decimal.parse((e['total'] as String?) ?? '0'),
          isMe: (e['isMe'] as bool?) ?? false,
        ),
    ],
  );
}
