import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/leaderboard/domain/entities/leaderboard.dart';
import 'package:bolui/features/leaderboard/presentation/providers/leaderboard_view_model.dart';

import '../../support/social_fixtures.dart';

LeaderboardEntry entry(
  String id,
  String name, {
  int? rank,
  String total = '0.00',
  bool isMe = false,
}) => LeaderboardEntry(
  user: user(id, name: name),
  rank: rank,
  ranked: rank != null,
  total: Decimal.parse(total),
  isMe: isMe,
);

Leaderboard board(
  List<LeaderboardEntry> entries, {
  List<LeaderboardTab>? tabs,
}) => Leaderboard(
  groupId: 'g1',
  groupName: 'Office Lunch',
  month: '2026-11',
  isCurrentMonth: true,
  tab: 'total',
  tabs:
      tabs ??
      const [
        LeaderboardTab(id: 'total', name: 'Total'),
        LeaderboardTab(id: 'food', name: 'Food', colorHex: '#E5483B'),
      ],
  entries: entries,
);

void main() {
  test('TC-LB-01 totals 100, 100, 250 rank 1, 1, 3; ties by display name', () {
    final rows = LeaderboardViewModel.rows(
      board([
        entry('c', 'Wei Jie', rank: 3, total: '250.00'),
        entry('b', 'Zara', rank: 1, total: '100.00'),
        entry('a', 'Farah', rank: 1, total: '100.00', isMe: true),
      ]),
    );
    expect(rows.map((r) => r.name), ['Farah', 'Zara', 'Wei Jie']);
    expect(rows.map((r) => r.rankLabel), ['1', '1', '3']);
    expect(rows.first.isMe, isTrue);
    expect(rows.map((r) => r.ranked), everyElement(isTrue));
  });

  test('TC-LB-02 members without payments are unranked at the bottom', () {
    final rows = LeaderboardViewModel.rows(
      board([
        entry('z', 'Ahmad'),
        entry('a', 'Farah', rank: 1, total: '80.00'),
        entry('y', 'Kev'),
      ]),
    );
    expect(rows.map((r) => r.name), ['Farah', 'Ahmad', 'Kev']);
    expect(rows.map((r) => r.ranked), [true, false, false]);
    expect(rows[1].rankLabel, '');
  });

  test('BR-LB-01 months: this month so far, then 11 past months', () {
    final m = LeaderboardViewModel.months(DateTime.utc(2026, 11, 30, 4));
    expect(m, hasLength(12));
    expect(m.first.wire, '2026-11');
    expect(m.first.isCurrent, isTrue);
    expect(m[1].wire, '2026-10');
    expect(m[1].isCurrent, isFalse);
    expect(m.last.wire, '2025-12');
  });

  test('the months start at the month the group was made (MYT)', () {
    final now = DateTime.utc(2026, 11, 30, 4);
    // 31 Aug 17:00 UTC is 1 Sep 01:00 MYT.
    final m = LeaderboardViewModel.months(
      now,
      since: DateTime.utc(2026, 8, 31, 17),
    );
    expect(m.map((e) => e.wire), ['2026-11', '2026-10', '2026-09']);
    expect(LeaderboardViewModel.months(now, since: now).map((e) => e.wire), [
      '2026-11',
    ]);
    expect(
      LeaderboardViewModel.months(now, since: DateTime.utc(2020)),
      hasLength(12),
    );
  });

  test('TC-LB-06 the MYT month: 30 Nov 16:30 UTC is already December', () {
    expect(
      LeaderboardViewModel.months(
        DateTime.utc(2026, 11, 30, 16, 30),
      ).first.wire,
      '2026-12',
    );
  });

  test('BR-LB-05 tabs come from the response with Total first', () {
    final tabs = LeaderboardViewModel.tabs(
      board(
        const [],
        tabs: const [
          LeaderboardTab(id: 'food', name: 'Food'),
          LeaderboardTab(id: 'total', name: 'Total'),
          LeaderboardTab(id: 'bills', name: 'Bills'),
        ],
      ),
    );
    expect(tabs.map((t) => t.id), ['total', 'food', 'bills']);
  });

  group('my gap', () {
    test('behind the person ranked just above me', () {
      final rows = LeaderboardViewModel.rows(
        board([
          entry('a', 'Aina', rank: 1, total: '80.00'),
          entry('b', 'Badrul', rank: 2, total: '118.00'),
          entry('m', 'Farah', rank: 3, total: '150.00', isMe: true),
        ]),
      );
      final g = LeaderboardViewModel.gap(rows)!;
      expect(g.kind, GapKind.behind);
      expect(g.amount, Decimal.parse('32.00'));
      expect(g.name, 'Badrul');
    });

    test('first: ahead of the next one; tied: level', () {
      final first = LeaderboardViewModel.gap(
        LeaderboardViewModel.rows(
          board([
            entry('m', 'Farah', rank: 1, total: '60.00', isMe: true),
            entry('a', 'Aina', rank: 2, total: '75.50'),
          ]),
        ),
      )!;
      expect(
        (first.kind, first.amount, first.name),
        (GapKind.ahead, Decimal.parse('15.50'), 'Aina'),
      );
      final tied = LeaderboardViewModel.gap(
        LeaderboardViewModel.rows(
          board([
            entry('a', 'Aina', rank: 1, total: '60.00'),
            entry('m', 'Zul', rank: 1, total: '60.00', isMe: true),
          ]),
        ),
      )!;
      expect((tied.kind, tied.name), (GapKind.level, 'Aina'));
    });

    test('none when I am unranked or alone', () {
      expect(
        LeaderboardViewModel.gap(
          LeaderboardViewModel.rows(
            board([
              entry('a', 'Aina', rank: 1, total: '60.00'),
              entry('m', 'Farah', isMe: true),
            ]),
          ),
        ),
        isNull,
      );
      expect(
        LeaderboardViewModel.gap(
          LeaderboardViewModel.rows(
            board([entry('m', 'Farah', rank: 1, total: '9.00', isMe: true)]),
          ),
        ),
        isNull,
      );
    });
  });
}
