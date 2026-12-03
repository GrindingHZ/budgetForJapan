import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/widgets/ui/ui.dart';
import 'package:bolui/features/groups/domain/entities/group.dart';
import 'package:bolui/features/groups/presentation/screens/group_screen.dart';
import 'package:bolui/features/groups/presentation/screens/groups_tab.dart';
import 'package:bolui/features/groups/presentation/widgets/removed_notices_gate.dart';
import 'package:bolui/features/leaderboard/domain/entities/leaderboard.dart';
import 'package:bolui/features/leaderboard/presentation/widgets/leaderboard_section.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';
import '../../support/social_harness.dart';

JoinRequest joinRequest(String id, String userId) => JoinRequest(
  id: id,
  groupId: 'g1',
  groupName: 'Housemates PJ',
  user: user(userId, name: 'Kev New'),
  status: JoinRequestStatus.pending,
  createdAt: DateTime.utc(2026, 11, 28),
  expiresAt: DateTime.utc(2026, 12, 5),
);

Leaderboard board(String month, String tab) => Leaderboard(
  groupId: 'g1',
  groupName: 'Office Lunch',
  month: month,
  isCurrentMonth: month == '2026-11',
  tab: tab,
  tabs: const [
    LeaderboardTab(id: 'total', name: 'Total'),
    LeaderboardTab(id: 'food', name: 'Food', colorHex: '#E5483B'),
  ],
  entries: [
    LeaderboardEntry(
      user: user('wj', name: 'Wei Jie'),
      rank: 3,
      ranked: true,
      total: Decimal.parse('250.00'),
      isMe: false,
    ),
    LeaderboardEntry(
      user: user('me', name: 'Farah'),
      rank: 1,
      ranked: true,
      total: Decimal.parse('100.00'),
      isMe: true,
    ),
    LeaderboardEntry(
      user: user('zz', name: 'Zara'),
      rank: 1,
      ranked: true,
      total: Decimal.parse('100.00'),
      isMe: false,
    ),
    LeaderboardEntry(
      user: user('kev', name: 'Kev'),
      rank: null,
      ranked: false,
      total: Decimal.zero,
      isMe: false,
    ),
  ],
);

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  group('Groups tab', () {
    appTest('lists my groups with members count and owner tag', (
      tester,
      app,
    ) async {
      s.groups.groups['g1'] = groupDetail('g1');
      s.groups.groups['g2'] = groupDetail(
        'g2',
        name: 'Office Lunch',
        isOwner: true,
        ownerId: 'me',
      );
      await app.pump(
        tester,
        const Scaffold(body: GroupsTab()),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.text('Housemates PJ'), findsOneWidget);
      expect(find.text('Office Lunch'), findsOneWidget);
      expect(find.text('2 members · Owner'), findsOneWidget);
      expect(find.text('2 of 5 groups'), findsOneWidget);
    });

    appTest('TC-GRP-01 create: 1–40 characters; opens the new group', (
      tester,
      app,
    ) async {
      await pumpRouted(
        tester,
        app,
        const Scaffold(body: GroupsTab()),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('groups-empty')), findsOneWidget);
      await tester.tap(find.byKey(const Key('groups-create')));
      await tester.pumpAndSettle();
      final ok = find.byKey(const Key('group-name-ok'));
      expect(tester.widget<PrimaryButton>(ok).onPressed, isNull);
      await tester.enterText(find.byKey(const Key('group-name')), 'x' * 41);
      await tester.pump();
      expect(find.text('At most 40 characters.'), findsOneWidget);
      expect(tester.widget<PrimaryButton>(ok).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('group-name')),
        'Office Lunch',
      );
      await tester.pump();
      await tester.tap(ok);
      await tester.pumpAndSettle();
      expect(s.groups.calls, contains('create'));
      expect(s.groups.groups['g-new']!.name, 'Office Lunch');
      expect(find.text('route /groups/g-new'), findsOneWidget);
    });

    appTest('GROUP_LIMIT_REACHED on create says you are in 5 groups', (
      tester,
      app,
    ) async {
      s.groups.fail['create'] = const ApiFailure(
        'GROUP_LIMIT_REACHED',
        statusCode: 409,
      );
      await app.pump(
        tester,
        const Scaffold(body: GroupsTab()),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('groups-create')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('group-name')), 'Sixth');
      await tester.pump();
      await tester.tap(find.byKey(const Key('group-name-ok')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'You are already in 5 groups, the most allowed. Leave one first.',
        ),
        findsOneWidget,
      );
    });

    appTest('TC-GRP-02 join by code (any case) sends GRP-XXXX', (
      tester,
      app,
    ) async {
      await app.pump(
        tester,
        const Scaffold(body: GroupsTab()),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('groups-join')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('join-code')), 'oops');
      await tester.tap(find.byKey(const Key('join-send')));
      await tester.pumpAndSettle();
      expect(find.text('A group code looks like GRP-7KQ2.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('join-code')), 'grp-7m2n');
      await tester.tap(find.byKey(const Key('join-send')));
      await tester.pumpAndSettle();
      expect(s.groups.joinedCode, 'GRP-7M2N');
      expect(
        find.text('Request sent to Office Lunch. The owner will approve it.'),
        findsOneWidget,
      );
    });

    appTest('TC-GRP-08 an old code is NOT_FOUND', (tester, app) async {
      s.groups.fail['join'] = const ApiFailure('NOT_FOUND', statusCode: 404);
      await app.pump(
        tester,
        const Scaffold(body: GroupsTab()),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('groups-join')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('join-code')), 'GRP-7M2N');
      await tester.tap(find.byKey(const Key('join-send')));
      await tester.pumpAndSettle();
      expect(
        find.text('No group has this code. The owner may have made a new one.'),
        findsOneWidget,
      );
    });
  });

  group('Group screen', () {
    appTest('TC-GRP-06 a member sees no owner actions; can leave', (
      tester,
      app,
    ) async {
      s.groups.groups['g1'] = groupDetail('g1');
      await app.pump(
        tester,
        const GroupScreen(groupId: 'g1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.text('GRP-7M2N'), findsOneWidget);
      expect(find.byKey(const Key('group-owner-menu')), findsNothing);
      expect(find.byKey(const Key('member-remove-owner')), findsNothing);
      expect(find.byKey(const Key('join-requests')), findsNothing);
      expect(find.text('Mei (you)'), findsOneWidget);
      expect(find.text('@owner · Owner'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('group-leave')));
      await tester.tap(find.byKey(const Key('group-leave')));
      await tester.pumpAndSettle();
      expect(find.text('Leave Housemates PJ?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('social-confirm-ok')));
      await tester.pumpAndSettle();
      expect(s.groups.removed, [('g1', 'me')]);
    });

    appTest('the code can be copied, shared and shown as QR', (
      tester,
      app,
    ) async {
      s.groups.groups['g1'] = groupDetail('g1');
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await app.pump(
        tester,
        const GroupScreen(groupId: 'g1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group-code-share')));
      expect(s.shared.single, contains('GRP-7M2N'));
      await tester.tap(find.byKey(const Key('group-code-copy')));
      await tester.pumpAndSettle();
      expect(find.text('Code copied'), findsOneWidget);
      expect(copied, 'GRP-7M2N');
      await tester.tap(find.byKey(const Key('group-code-qr')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group-qr')), findsOneWidget);
    });

    appTest('TC-GRP-03/04/05 the owner approves; the limits have their copy', (
      tester,
      app,
    ) async {
      s.groups.groups['g1'] = groupDetail(
        'g1',
        isOwner: true,
        ownerId: 'me',
        members: [
          member('me', owner: true, name: 'Mei'),
          member('arif'),
        ],
      );
      s.groups.requests['g1'] = [
        joinRequest('j1', 'kev.new'),
        joinRequest('j2', 'ali'),
      ];
      await app.pump(
        tester,
        const GroupScreen(groupId: 'g1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group-owner-menu')), findsOneWidget);
      expect(find.text('Asking to join (2)'), findsOneWidget);
      for (final (code, status, text) in [
        ('GROUP_FULL', 409, 'This group is full (10 members).'),
        (
          'GROUP_LIMIT_REACHED',
          409,
          'They are already in 5 groups, the most allowed.',
        ),
        ('REQUEST_EXPIRED', 410, 'This request has expired.'),
      ]) {
        s.groups.fail['approve'] = ApiFailure(code, statusCode: status);
        await tester.tap(find.byKey(const Key('join-approve-j1')));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget, reason: code);
      }
      s.groups.fail.remove('approve');
      await tester.tap(find.byKey(const Key('join-approve-j2')));
      await tester.pumpAndSettle();
      expect(find.text('Kev New joined the group'), findsOneWidget);
      expect(find.byKey(const Key('join-request-j2')), findsNothing);
    });

    appTest('BR-GRP-04 the owner removes a member, renames, makes a new code', (
      tester,
      app,
    ) async {
      s.groups.groups['g1'] = groupDetail(
        'g1',
        isOwner: true,
        ownerId: 'me',
        members: [
          member('me', owner: true, name: 'Mei'),
          member('arif', name: 'Arif'),
        ],
      );
      await app.pump(
        tester,
        const GroupScreen(groupId: 'g1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('member-remove-me')), findsNothing);
      await tester.tap(find.byKey(const Key('member-remove-arif')));
      await tester.pumpAndSettle();
      expect(find.text('Remove Arif from Housemates PJ?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('social-confirm-ok')));
      await tester.pumpAndSettle();
      expect(s.groups.removed, [('g1', 'arif')]);

      await tester.tap(find.byKey(const Key('group-owner-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group-new-code')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('social-confirm-ok')));
      await tester.pumpAndSettle();
      expect(find.text('GRP-9XYZ'), findsOneWidget);

      await tester.tap(find.byKey(const Key('group-owner-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group-rename')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('group-name')), 'PJ Crew');
      await tester.pump();
      await tester.tap(find.byKey(const Key('group-name-ok')));
      await tester.pumpAndSettle();
      expect(find.text('PJ Crew'), findsWidgets);
    });

    appTest('a group I left or never joined is not shown', (tester, app) async {
      await app.pump(
        tester,
        const GroupScreen(groupId: 'nope'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('This group is gone, or you are no longer a member.'),
        findsOneWidget,
      );
    });
  });

  group('Leaderboard (section 8)', () {
    appTest('TC-LB-01/02 ranks 1, 1, 3, unranked at the bottom, me '
        'highlighted', (tester, app) async {
      s.leaderboard.answer = (g, m, t) => board(m!, t!);
      s.groups.groups['g1'] = groupDetail('g1');
      await app.pump(
        tester,
        GroupScreen(
          groupId: 'g1',
          leaderboard: (id) => LeaderboardSection(groupId: id),
        ),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(s.leaderboard.queries.single, ('g1', '2026-11', 'total'));
      expect(find.text('November 2026 (so far)'), findsOneWidget);
      expect(find.text('Farah (you)'), findsOneWidget);
      expect(find.text('No payments yet this month'), findsOneWidget);
      final order = [
        for (final id in ['me', 'zz', 'wj', 'kev'])
          tester.getTopLeft(find.byKey(Key('lb-row-$id'))).dy,
      ];
      expect(order, List.of(order)..sort());
      expect(
        [
          for (final id in ['me', 'zz', 'wj'])
            tester.widget<Text>(find.byKey(Key('lb-rank-$id'))).data,
        ],
        ['1', '1', '3'],
      );
      expect(find.text('RM 250.00'), findsOneWidget);
      expect(find.byKey(const Key('lb-total-kev')), findsNothing);
    });

    appTest('BR-LB-05 a tab and BR-LB-01 a past month load their page', (
      tester,
      app,
    ) async {
      s.leaderboard.answer = (g, m, t) => board(m!, t!);
      await app.pump(
        tester,
        const Scaffold(
          body: SingleChildScrollView(child: LeaderboardSection(groupId: 'g1')),
        ),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(s.leaderboard.queries.last, ('g1', '2026-11', 'food'));
      await tester.tap(find.text('Oct'));
      await tester.pumpAndSettle();
      expect(s.leaderboard.queries.last, ('g1', '2026-10', 'food'));
      expect(find.text('October 2026'), findsOneWidget);
      expect(
        find.text('This month so far. Lowest spending ranks first.'),
        findsNothing,
      );
    });

    appTest('the month strip starts at the month the group was made', (
      tester,
      app,
    ) async {
      s.leaderboard.answer = (g, m, t) => board(m!, t!);
      s.groups.groups['g1'] = groupDetail(
        'g1',
        createdAt: DateTime.utc(2026, 9, 14),
      );
      await app.pump(
        tester,
        const Scaffold(
          body: SingleChildScrollView(child: LeaderboardSection(groupId: 'g1')),
        ),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      for (final m in ['Sep', 'Oct', 'Nov']) {
        expect(find.text(m), findsOneWidget);
      }
      expect(find.text('Aug'), findsNothing);
      expect(find.text('Apr'), findsNothing);
    });

    appTest('TC-LB-08 a non-member gets NOT_FOUND', (tester, app) async {
      s.leaderboard.fail['leaderboard'] = const ApiFailure(
        'NOT_FOUND',
        statusCode: 404,
      );
      await app.pump(
        tester,
        const Scaffold(body: LeaderboardSection(groupId: 'g1')),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.text('This is no longer there.'), findsOneWidget);
    });
  });

  appTest('TC-GRP-09 a removed member sees the notice once', (
    tester,
    app,
  ) async {
    s.groups.notices.add(
      const RemovedNotice(
        id: 'n1',
        groupName: 'Office Lunch',
        message: 'You were removed from Office Lunch',
      ),
    );
    await app.pump(
      tester,
      const RemovedNoticesGate(child: Scaffold(body: Text('home'))),
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    expect(find.text('You were removed from Office Lunch'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    // Resume: the server consumed it; nothing shows again.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('removed-notice')), findsNothing);
    expect(s.groups.calls.where((c) => c == 'notices'), hasLength(2));
  });
}
