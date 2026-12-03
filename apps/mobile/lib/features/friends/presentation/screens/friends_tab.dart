import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/qr_scan_screen.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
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
    showToast(context, l.friendsCodeInvalid, error: true);
    return;
  }
  await context.pushOnce(Routes.friendsAddCode(code));
}

class _FriendsBody extends ConsumerWidget {
  const _FriendsBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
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
      const SizedBox(height: AppSpace.s8),
      ListCell.navigation(
        key: const Key('friends-add'),
        media: const IconCircle(PhosphorIconsRegular.userPlus),
        title: l.friendsAdd,
        description: l.friendsAddDesc,
        onTap: () => context.pushOnce(Routes.friendsAdd),
      ),
      ListCell.navigation(
        key: const Key('friends-scan'),
        media: const IconCircle(PhosphorIconsRegular.scan),
        title: l.friendsScan,
        description: l.friendsScanDesc,
        onTap: () => scanFriendQr(context),
      ),
      ListCell.navigation(
        key: const Key('friends-my-qr'),
        media: const IconCircle(PhosphorIconsRegular.qrCode),
        title: l.friendsMyQr,
        description: l.friendsMyQrDesc,
        onTap: () => context.pushOnce(Routes.friendsQr),
      ),
    ];

    final inList = incoming.value ?? const <FriendRequest>[];
    if (inList.isNotEmpty) {
      children.add(SectionHeader(title: l.friendsRequestsIn(inList.length)));
      for (final r in inList) {
        children.add(
          Column(
            key: Key('request-in-${r.id}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PersonTile(
                user: r.user,
                subtitle: l.friendsWantsToBeFriends(r.user.username),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter + AppSize.media + AppSpace.s12,
                  0,
                  AppSpace.gutter,
                  AppSpace.s12,
                ),
                child: ButtonPair(
                  primary: PrimaryButton(
                    key: Key('friend-accept-${r.id}'),
                    label: l.socialAccept,
                    compact: true,
                    onPressed: () => runSocialAction(
                      context,
                      () => actions.accept(r.id),
                      kind: SocialAction.friendAnswer,
                      once: ('friend-request', r.id),
                      success: l.friendsNowFriends(r.user.name),
                    ),
                  ),
                  secondary: SecondaryButton(
                    key: Key('friend-decline-${r.id}'),
                    label: l.socialDecline,
                    compact: true,
                    onPressed: () => runSocialAction(
                      context,
                      () => actions.decline(r.id),
                      kind: SocialAction.friendAnswer,
                      once: ('friend-request', r.id),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }

    final outList = outgoing.value ?? const <FriendRequest>[];
    if (outList.isNotEmpty) {
      children.add(SectionHeader(title: l.friendsRequestsOut(outList.length)));
      for (final r in outList) {
        children.add(
          PersonTile(
            key: Key('request-out-${r.id}'),
            user: r.user,
            trailing: SecondaryButton(
              key: Key('friend-cancel-${r.id}'),
              label: l.cancel,
              compact: true,
              expand: false,
              onPressed: () => runSocialAction(
                context,
                () => actions.cancel(r.id),
                kind: SocialAction.friendAnswer,
                once: ('friend-request', r.id),
              ),
            ),
          ),
        );
      }
    }

    switch (friends) {
      case AsyncData(:final value):
        children.add(SectionHeader(title: l.friendsCount(value.length)));
        if (value.isEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter,
                vertical: AppSpace.s8,
              ),
              child: Text(
                l.friendsEmpty,
                key: const Key('friends-empty'),
                style: AppText.body.copyWith(color: c.fgMuted),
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
      case AsyncValue(:final error?):
        children.add(
          SocialErrorView(
            message: SocialErrors.text(l, error),
            onRetry: actions.refresh,
          ),
        );
      default:
        children.addAll([
          const SizedBox(height: AppSpace.s24),
          const SkeletonListCell(),
          const SkeletonListCell(),
          const SkeletonListCell(),
        ]);
    }

    children.addAll([
      const SizedBox(height: AppSpace.s16),
      ListCell.navigation(
        key: const Key('friends-blocked'),
        media: const IconCircle(PhosphorIconsRegular.prohibit),
        title: l.friendsBlockedTitle,
        onTap: () => context.pushOnce(Routes.friendsBlocks),
      ),
    ]);

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        key: const Key('friends-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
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
      tooltip: l.socialMore,
      icon: Icon(
        PhosphorIconsRegular.dotsThreeVertical,
        color: context.colors.fgMuted,
      ),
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
          child: Text(
            l.friendsBlock,
            style: TextStyle(color: context.colors.fgNegative),
          ),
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
