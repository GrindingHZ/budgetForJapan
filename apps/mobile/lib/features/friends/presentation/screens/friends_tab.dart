import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/qr_scan_screen.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../domain/entities/friends.dart';
import '../../domain/rules/friend_code_rules.dart';
import '../providers/friends_providers.dart';
import '../widgets/person_tile.dart';

/// Friends (spec 10.1): list, requests in/out, my QR, search. Add, accept,
/// decline, remove, block.
class FriendsTab extends StatelessWidget {
  const FriendsTab({super.key});

  @override
  Widget build(BuildContext context) => const OnlineGate(child: _FriendsBody());
}

/// Opens the scanner and then the Add friend confirm screen (TC-FRD-02).
Future<void> scanFriendQr(BuildContext context) async {
  final l = context.l10n;
  final raw = await QrScanScreen.scan(
    context,
    title: l.friendsScanTitle,
    hint: l.friendsScanHint,
  );
  if (raw == null || !context.mounted) return;
  final code = FriendCodeRules.parse(raw);
  if (code == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.friendsCodeInvalid)));
    return;
  }
  await context.pushOnce(Routes.friendsAddCode(code));
}

class _FriendsBody extends ConsumerWidget {
  const _FriendsBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final friends = ref.watch(friendsListProvider);
    final incoming = ref.watch(
      friendRequestsProvider(RequestDirection.incoming),
    );
    final outgoing = ref.watch(
      friendRequestsProvider(RequestDirection.outgoing),
    );
    final actions = ref.read(friendsActionsProvider);

    Future<void> refresh() async {
      actions.refresh();
      await ref.read(friendsListProvider.future).catchError((_) => <Friend>[]);
    }

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          BoLuiSpace.m,
          BoLuiSpace.m,
          BoLuiSpace.m,
          0,
        ),
        child: Wrap(
          spacing: BoLuiSpace.s,
          runSpacing: BoLuiSpace.s,
          children: [
            FilledButton.icon(
              key: const Key('friends-add'),
              onPressed: () => context.pushOnce(Routes.friendsAdd),
              icon: const Icon(Icons.person_add_alt),
              label: Text(l.friendsAdd),
            ),
            OutlinedButton.icon(
              key: const Key('friends-my-qr'),
              onPressed: () => context.pushOnce(Routes.friendsQr),
              icon: const Icon(Icons.qr_code),
              label: Text(l.friendsMyQr),
            ),
            OutlinedButton.icon(
              key: const Key('friends-scan'),
              onPressed: () => scanFriendQr(context),
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(l.friendsScan),
            ),
            TextButton(
              key: const Key('friends-blocked'),
              onPressed: () => context.pushOnce(Routes.friendsBlocks),
              child: Text(l.friendsBlockedTitle),
            ),
          ],
        ),
      ),
    ];

    final inList = incoming.value ?? const <FriendRequest>[];
    if (inList.isNotEmpty) {
      children.add(SectionHeader(l.friendsRequestsIn(inList.length)));
      for (final r in inList) {
        children.add(
          PersonTile(
            key: Key('request-in-${r.id}'),
            user: r.user,
            subtitle: l.friendsWantsToBeFriends(r.user.username),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  key: Key('friend-decline-${r.id}'),
                  onPressed: () => runSocialAction(
                    context,
                    () => actions.decline(r.id),
                    kind: SocialAction.friendAnswer,
                    once: ('friend-request', r.id),
                  ),
                  child: Text(l.socialDecline),
                ),
                FilledButton(
                  key: Key('friend-accept-${r.id}'),
                  onPressed: () => runSocialAction(
                    context,
                    () => actions.accept(r.id),
                    kind: SocialAction.friendAnswer,
                    once: ('friend-request', r.id),
                    success: l.friendsNowFriends(r.user.name),
                  ),
                  child: Text(l.socialAccept),
                ),
              ],
            ),
          ),
        );
      }
    }

    final outList = outgoing.value ?? const <FriendRequest>[];
    if (outList.isNotEmpty) {
      children.add(SectionHeader(l.friendsRequestsOut(outList.length)));
      for (final r in outList) {
        children.add(
          PersonTile(
            key: Key('request-out-${r.id}'),
            user: r.user,
            trailing: TextButton(
              key: Key('friend-cancel-${r.id}'),
              onPressed: () => runSocialAction(
                context,
                () => actions.cancel(r.id),
                kind: SocialAction.friendAnswer,
                once: ('friend-request', r.id),
              ),
              child: Text(l.cancel),
            ),
          ),
        );
      }
    }

    switch (friends) {
      case AsyncData(:final value):
        children.add(SectionHeader(l.friendsCount(value.length)));
        if (value.isEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: Text(
                l.friendsEmpty,
                key: const Key('friends-empty'),
                style: BoLuiType.body.copyWith(
                  color: BoLuiColors.of(context).muted,
                ),
              ),
            ),
          );
        }
        for (final f in value) {
          children.add(
            PersonTile(
              key: Key('friend-${f.user.id}'),
              user: f.user,
              trailing: _FriendMenu(friend: f),
            ),
          );
        }
      case AsyncError(:final error):
        children.add(
          SocialErrorView(
            message: SocialErrors.text(l, error),
            onRetry: actions.refresh,
          ),
        );
      default:
        children.add(
          const Padding(
            padding: EdgeInsets.all(BoLuiSpace.l),
            child: Center(child: CircularProgressIndicator()),
          ),
        );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        key: const Key('friends-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: BoLuiSpace.xl),
        children: children,
      ),
    );
  }
}

enum _FriendAction { remove, block }

class _FriendMenu extends ConsumerWidget {
  const _FriendMenu({required this.friend});

  final Friend friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(friendsActionsProvider);
    final name = friend.user.name;
    return PopupMenuButton<_FriendAction>(
      key: Key('friend-menu-${friend.user.id}'),
      onSelected: (a) async {
        switch (a) {
          case _FriendAction.remove:
            if (!await confirmSocial(
              context,
              title: l.friendsRemoveTitle(name),
              body: l.friendsRemoveBody,
              confirm: l.friendsRemove,
              danger: true,
            )) {
              return;
            }
            if (!context.mounted) return;
            await runSocialAction(
              context,
              () => actions.remove(friend.user.id),
              success: l.friendsRemoved(name),
            );
          case _FriendAction.block:
            await blockPerson(context, ref, friend.user.id, name);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          key: const Key('friend-remove'),
          value: _FriendAction.remove,
          child: Text(l.friendsRemove),
        ),
        PopupMenuItem(
          key: const Key('friend-block'),
          value: _FriendAction.block,
          child: Text(l.friendsBlock),
        ),
      ],
    );
  }
}

/// BR-FRD-04: block after a confirm.
Future<void> blockPerson(
  BuildContext context,
  WidgetRef ref,
  String userId,
  String name,
) async {
  final l = context.l10n;
  if (!await confirmSocial(
    context,
    title: l.friendsBlockTitle(name),
    body: l.friendsBlockBody,
    confirm: l.friendsBlock,
    danger: true,
  )) {
    return;
  }
  if (!context.mounted) return;
  await runSocialAction(
    context,
    () => ref.read(friendsActionsProvider).block(userId),
    success: l.friendsBlocked(name),
  );
}
