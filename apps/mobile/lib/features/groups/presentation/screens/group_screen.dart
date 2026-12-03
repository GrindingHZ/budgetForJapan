import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../friends/domain/entities/user_summary.dart';
import '../../domain/entities/group.dart';
import '../providers/groups_providers.dart';
import '../widgets/group_code_qr.dart';
import 'groups_tab.dart';

/// Group (spec 10.1): header with the name, members and code (copy, share,
/// QR), the leaderboard, members, and for the owner the requests, rename,
/// new code and remove (BR-GRP-02..04).
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId, this.leaderboard});

  final String groupId;

  /// The leaderboard section (features/leaderboard), given by the router so
  /// this feature does not import it (TR-ARC-04).
  final Widget Function(String groupId)? leaderboard;

  static bool _gone(Object error) =>
      error is ApiFailure && error.code == ApiErrorCode.notFound;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final group = ref.watch(groupDetailProvider(groupId));
    final g = group.value;
    return Scaffold(
      appBar: AppTopBar(
        action: g != null && g.isOwner ? _OwnerMenu(group: g) : null,
      ),
      body: OnlineGate(
        child: switch (group) {
          AsyncValue(:final value?) => _GroupBody(
            group: value,
            leaderboard: leaderboard,
          ),
          AsyncValue(:final error?) => SocialErrorView(
            title: _gone(error) ? l.groupNotFoundTitle : null,
            message: _gone(error)
                ? l.groupNotFound
                : SocialErrors.text(l, error),
            error: error,
            illustration: _gone(error) ? BoLuiIllustration.groups : null,
            onRetry: () => ref.invalidate(groupDetailProvider(groupId)),
          ),
          _ => ListView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
            children: const [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 200, height: 28),
                    SizedBox(height: AppSpace.s16),
                    Skeleton(width: 140, height: 32, radius: AppRadius.pill),
                    SizedBox(height: AppSpace.s32),
                  ],
                ),
              ),
              SkeletonListCell(),
              SkeletonListCell(),
              SkeletonListCell(),
            ],
          ),
        },
      ),
    );
  }
}

class _GroupBody extends ConsumerWidget {
  const _GroupBody({required this.group, this.leaderboard});

  final GroupDetail group;
  final Widget Function(String groupId)? leaderboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final g = group;
    final me = ref.watch(currentUserIdProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(groupDetailProvider(g.id));
        ref.invalidate(joinRequestsProvider(g.id));
      },
      child: ListView(
        key: const Key('group-body'),
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          _Header(group: g),
          if (g.isOwner) _JoinRequests(group: g),
          ?leaderboard?.call(g.id),
          SectionHeader(
            title: l.groupMembersTitle(g.memberCount, g.maxMembers),
          ),
          for (final m in g.members)
            ListCell(
              key: Key('member-${m.user.id}'),
              media: UserAvatar(name: m.user.name, photoUrl: m.user.avatarUrl),
              title: m.user.id == me ? l.groupYou(m.user.name) : m.user.name,
              description: [
                '@${m.user.username}',
                if (m.isOwner) l.groupOwnerTag,
              ].join(' · '),
              end: g.isOwner && m.user.id != me
                  ? IconButton(
                      key: Key('member-remove-${m.user.id}'),
                      tooltip: l.groupRemoveMember,
                      icon: Icon(
                        PhosphorIconsRegular.userMinus,
                        color: c.fgMuted,
                      ),
                      onPressed: () => _remove(context, ref, m),
                    )
                  : null,
            ),
          const SizedBox(height: AppSpace.s16),
          ListCell.destructive(
            key: const Key('group-leave'),
            media: IconCircle.category(
              PhosphorIconsRegular.signOut,
              tint: c.fgNegative,
            ),
            title: l.groupLeave,
            onTap: () => _leave(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    GroupMember m,
  ) async {
    final l = context.l10n;
    if (!await confirmSocial(
      context,
      title: l.groupRemoveTitle(m.user.name, group.name),
      body: l.groupRemoveBody,
      confirm: l.groupRemoveMember,
      danger: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    await runSocialAction(
      context,
      () => ref.read(groupsActionsProvider).removeMember(group.id, m.user.id),
      kind: SocialAction.groupOwner,
      success: l.groupMemberRemoved(m.user.name),
    );
  }

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final navigator = Navigator.of(context);
    if (!await confirmSocial(
      context,
      title: l.groupLeaveTitle(group.name),
      body: group.isOwner ? l.groupLeaveOwnerBody : l.groupLeaveBody,
      confirm: l.groupLeave,
      danger: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    final ok = await runSocialAction(context, () async {
      await ref.read(groupsActionsProvider).leave(group.id);
      return true;
    }, success: l.groupLeft(group.name));
    if (ok == true) await navigator.maybePop();
  }
}

/// Name, member avatars and count, then the code as pills: copy, share, QR.
class _Header extends ConsumerWidget {
  const _Header({required this.group});

  final GroupDetail group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final g = group;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s8,
        AppSpace.gutter,
        AppSpace.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(g.name, style: AppText.title1.copyWith(color: c.fg)),
          ),
          const SizedBox(height: AppSpace.s12),
          Row(
            children: [
              _AvatarStack(users: [for (final m in g.members) m.user]),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: Text(
                  l.groupMembersCount(g.memberCount),
                  style: AppText.label2.copyWith(color: c.fgMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s24),
          Text(l.groupCodeLabel, style: AppText.label1.copyWith(color: c.fg)),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              TopBarPill(
                key: const Key('group-code-copy'),
                icon: PhosphorIconsRegular.copy,
                label: g.code,
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: g.code));
                  if (!context.mounted) return;
                  showToast(
                    context,
                    l.groupCodeCopied,
                    icon: PhosphorIconsFill.checkCircle,
                  );
                },
              ),
              TopBarPill(
                key: const Key('group-code-share'),
                icon: PhosphorIconsRegular.shareNetwork,
                label: l.share,
                onTap: () => ref.read(textShareProvider)(
                  l.groupShareText(g.name, g.code),
                ),
              ),
              TopBarPill(
                key: const Key('group-code-qr'),
                icon: PhosphorIconsRegular.qrCode,
                label: l.groupShowQr,
                onTap: () =>
                    showGroupCodeQr(context, name: g.name, code: g.code),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            l.groupCodeHint,
            style: AppText.label2.copyWith(color: c.fgMuted),
          ),
        ],
      ),
    );
  }
}

/// Up to five overlapping member avatars, each ringed in the screen colour.
class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.users});

  final List<UserSummary> users;

  static const _size = 32.0;
  static const _step = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = users.take(5).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: _size + _step * (shown.length - 1),
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: _step * i,
              child: Container(
                decoration: BoxDecoration(
                  color: c.bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.bg, width: 2),
                ),
                child: UserAvatar(
                  name: shown[i].name,
                  photoUrl: shown[i].avatarUrl,
                  radius: _size / 2 - 2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// BR-GRP-03: the owner approves or declines; limits are checked then
/// (GROUP_FULL, GROUP_LIMIT_REACHED, REQUEST_EXPIRED).
class _JoinRequests extends ConsumerWidget {
  const _JoinRequests({required this.group});

  final GroupDetail group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final requests = ref.watch(joinRequestsProvider(group.id));
    final list = requests.value ?? const <JoinRequest>[];
    if (list.isEmpty) return const SizedBox.shrink();
    final actions = ref.read(groupsActionsProvider);
    return Column(
      key: const Key('join-requests'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.groupRequestsTitle(list.length)),
        for (final r in list)
          Column(
            key: Key('join-request-${r.id}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListCell(
                media: UserAvatar(
                  name: r.user.name,
                  photoUrl: r.user.avatarUrl,
                ),
                title: r.user.name,
                description: '@${r.user.username}',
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
                    key: Key('join-approve-${r.id}'),
                    label: l.groupApprove,
                    compact: true,
                    onPressed: () => runSocialAction(
                      context,
                      () => actions.approve(group.id, r.id),
                      kind: SocialAction.groupApprove,
                      once: ('join-request', r.id),
                      success: l.groupApproved(r.user.name),
                    ),
                  ),
                  secondary: SecondaryButton(
                    key: Key('join-decline-${r.id}'),
                    label: l.socialDecline,
                    compact: true,
                    onPressed: () => runSocialAction(
                      context,
                      () => actions.decline(group.id, r.id),
                      kind: SocialAction.groupApprove,
                      once: ('join-request', r.id),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

enum _OwnerAction { rename, newCode }

class _OwnerMenu extends ConsumerWidget {
  const _OwnerMenu({required this.group});

  final GroupDetail group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(groupsActionsProvider);
    return PopupMenuButton<_OwnerAction>(
      key: const Key('group-owner-menu'),
      tooltip: l.socialMore,
      icon: const Icon(PhosphorIconsRegular.dotsThreeVertical),
      onSelected: (a) async {
        switch (a) {
          case _OwnerAction.rename:
            final name = await GroupNameScreen.open(
              context,
              title: l.groupRename,
              confirm: l.save,
              initial: group.name,
            );
            if (name == null || name == group.name || !context.mounted) return;
            await runSocialAction(
              context,
              () => actions.rename(group.id, name),
              kind: SocialAction.groupOwner,
            );
          case _OwnerAction.newCode:
            if (!await confirmSocial(
              context,
              title: l.groupNewCodeTitle,
              body: l.groupNewCodeBody(group.code),
              confirm: l.groupNewCode,
            )) {
              return;
            }
            if (!context.mounted) return;
            await runSocialAction(
              context,
              () => actions.newCode(group.id),
              kind: SocialAction.groupOwner,
              success: l.groupNewCodeDone,
            );
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          key: const Key('group-rename'),
          value: _OwnerAction.rename,
          child: Text(l.groupRename),
        ),
        PopupMenuItem(
          key: const Key('group-new-code'),
          value: _OwnerAction.newCode,
          child: Text(l.groupNewCode),
        ),
      ],
    );
  }
}
