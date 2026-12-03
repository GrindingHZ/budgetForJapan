import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/entities/group.dart';
import '../providers/groups_providers.dart';
import '../widgets/group_code_qr.dart';
import 'groups_tab.dart';

/// Group (spec 10.1): header with the code (copy, share, QR), the
/// leaderboard, members, and for the owner the requests, rename, new code
/// and remove (BR-GRP-02..04).
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId, this.leaderboard});

  final String groupId;

  /// The leaderboard section (features/leaderboard), given by the router so
  /// this feature does not import it (TR-ARC-04).
  final Widget Function(String groupId)? leaderboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final group = ref.watch(groupDetailProvider(groupId));
    final g = group.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(g?.name ?? l.socialGroups),
        actions: [if (g != null && g.isOwner) _OwnerMenu(group: g)],
      ),
      body: OnlineGate(
        child: switch (group) {
          AsyncValue(:final value?) => _GroupBody(
            group: value,
            leaderboard: leaderboard,
          ),
          AsyncError(:final error) => SocialErrorView(
            message: error is ApiFailure && error.code == ApiErrorCode.notFound
                ? l.groupNotFound
                : SocialErrors.text(l, error),
            onRetry: () => ref.invalidate(groupDetailProvider(groupId)),
          ),
          _ => const Center(child: CircularProgressIndicator()),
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
    final c = BoLuiColors.of(context);
    final g = group;
    final me = ref.watch(currentUserIdProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(groupDetailProvider(g.id));
        ref.invalidate(joinRequestsProvider(g.id));
      },
      child: ListView(
        key: const Key('group-body'),
        padding: const EdgeInsets.only(bottom: BoLuiSpace.xl),
        children: [
          _CodeHeader(group: g),
          if (g.isOwner) _JoinRequests(group: g),
          ?leaderboard?.call(g.id),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.xs,
            ),
            child: Text(
              l.groupMembersTitle(g.memberCount, g.maxMembers),
              style: BoLuiType.label.copyWith(color: c.muted),
            ),
          ),
          for (final m in g.members)
            ListTile(
              key: Key('member-${m.user.id}'),
              leading: UserAvatar(name: m.user.name),
              title: Text(
                m.user.id == me ? l.groupYou(m.user.name) : m.user.name,
                style: BoLuiType.body,
              ),
              subtitle: Text(
                [
                  '@${m.user.username}',
                  if (m.isOwner) l.groupOwnerTag,
                ].join(' · '),
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
              trailing: g.isOwner && m.user.id != me
                  ? IconButton(
                      key: Key('member-remove-${m.user.id}'),
                      tooltip: l.groupRemoveMember,
                      icon: const Icon(Icons.person_remove_outlined),
                      onPressed: () => _remove(context, ref, m),
                    )
                  : null,
            ),
          const SizedBox(height: BoLuiSpace.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
            child: OutlinedButton.icon(
              key: const Key('group-leave'),
              style: OutlinedButton.styleFrom(foregroundColor: c.danger),
              onPressed: () => _leave(context, ref),
              icon: const Icon(Icons.logout),
              label: Text(l.groupLeave),
            ),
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

class _CodeHeader extends ConsumerWidget {
  const _CodeHeader({required this.group});

  final GroupDetail group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final g = group;
    return Card(
      margin: const EdgeInsets.all(BoLuiSpace.m),
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.groupCodeLabel,
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
            const SizedBox(height: BoLuiSpace.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    g.code,
                    key: const Key('group-code'),
                    style: BoLuiType.title.copyWith(
                      fontFeatures: BoLuiType.tabular,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('group-code-copy'),
                  tooltip: l.groupCopyCode,
                  icon: const Icon(Icons.copy_outlined),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: g.code));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l.groupCodeCopied)));
                  },
                ),
                IconButton(
                  key: const Key('group-code-share'),
                  tooltip: l.share,
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => ref.read(textShareProvider)(
                    l.groupShareText(g.name, g.code),
                  ),
                ),
                IconButton(
                  key: const Key('group-code-qr'),
                  tooltip: l.groupShowQr,
                  icon: const Icon(Icons.qr_code),
                  onPressed: () =>
                      showGroupCodeQr(context, name: g.name, code: g.code),
                ),
              ],
            ),
            Text(
              l.groupCodeHint,
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
          ],
        ),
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
    final c = BoLuiColors.of(context);
    final requests = ref.watch(joinRequestsProvider(group.id));
    final list = requests.value ?? const <JoinRequest>[];
    if (list.isEmpty) return const SizedBox.shrink();
    final actions = ref.read(groupsActionsProvider);
    return Card(
      key: const Key('join-requests'),
      margin: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.m,
              0,
            ),
            child: Text(
              l.groupRequestsTitle(list.length),
              style: BoLuiType.label.copyWith(color: c.muted),
            ),
          ),
          for (final r in list)
            ListTile(
              key: Key('join-request-${r.id}'),
              leading: UserAvatar(name: r.user.name),
              title: Text(r.user.name, style: BoLuiType.body),
              subtitle: Text(
                '@${r.user.username}',
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    key: Key('join-decline-${r.id}'),
                    onPressed: () => runSocialAction(
                      context,
                      () => actions.decline(group.id, r.id),
                      kind: SocialAction.groupApprove,
                      once: ('join-request', r.id),
                    ),
                    child: Text(l.socialDecline),
                  ),
                  FilledButton(
                    key: Key('join-approve-${r.id}'),
                    onPressed: () => runSocialAction(
                      context,
                      () => actions.approve(group.id, r.id),
                      kind: SocialAction.groupApprove,
                      once: ('join-request', r.id),
                      success: l.groupApproved(r.user.name),
                    ),
                    child: Text(l.groupApprove),
                  ),
                ],
              ),
            ),
        ],
      ),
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
      onSelected: (a) async {
        switch (a) {
          case _OwnerAction.rename:
            final name = await showDialog<String>(
              context: context,
              builder: (_) => GroupNameDialog(
                title: l.groupRename,
                confirm: l.save,
                initial: group.name,
              ),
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
