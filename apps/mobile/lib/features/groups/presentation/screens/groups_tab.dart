import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/social.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/qr_scan_screen.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../domain/entities/group.dart';
import '../../domain/rules/group_rules.dart';
import '../providers/groups_providers.dart';

/// Groups (spec 10.1): my groups; create, join by code.
class GroupsTab extends StatelessWidget {
  const GroupsTab({super.key});

  @override
  Widget build(BuildContext context) => const OnlineGate(child: _GroupsBody());
}

class _GroupsBody extends ConsumerWidget {
  const _GroupsBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final groups = ref.watch(myGroupsProvider);
    final count = groups.value?.length ?? 0;
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(
        BoLuiSpace.m,
        BoLuiSpace.m,
        BoLuiSpace.m,
        BoLuiSpace.s,
      ),
      child: Wrap(
        spacing: BoLuiSpace.s,
        runSpacing: BoLuiSpace.s,
        children: [
          FilledButton.icon(
            key: const Key('groups-create'),
            onPressed: () => createGroup(context, ref),
            icon: const Icon(Icons.group_add_outlined),
            label: Text(l.groupsCreate),
          ),
          OutlinedButton.icon(
            key: const Key('groups-join'),
            onPressed: () => joinGroup(context, ref),
            icon: const Icon(Icons.login),
            label: Text(l.groupsJoin),
          ),
        ],
      ),
    );
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(myGroupsProvider);
        await ref
            .read(myGroupsProvider.future)
            .catchError((_) => <GroupSummary>[]);
      },
      child: ListView(
        key: const Key('groups-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          actions,
          if (groups.hasValue)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
              child: Text(
                l.groupsCount(count, GroupRules.maxGroups),
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            ),
          ...switch (groups) {
            AsyncData(:final value) when value.isEmpty => [
              Padding(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                child: Text(
                  l.groupsEmpty,
                  key: const Key('groups-empty'),
                  style: BoLuiType.body.copyWith(color: c.muted),
                ),
              ),
            ],
            AsyncData(:final value) => [
              for (final g in value) _GroupTile(group: g),
            ],
            AsyncError(:final error) => [
              SocialErrorView(
                message: SocialErrors.text(l, error),
                onRetry: () => ref.invalidate(myGroupsProvider),
              ),
            ],
            _ => [
              const Padding(
                padding: EdgeInsets.all(BoLuiSpace.l),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group});

  final GroupSummary group;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: BoLuiSpace.m,
        vertical: BoLuiSpace.xs,
      ),
      child: ListTile(
        key: Key('group-${group.id}'),
        onTap: () => context.pushOnce(Routes.group(group.id)),
        leading: Icon(Icons.groups_outlined, color: c.primary),
        title: Text(group.name, style: BoLuiType.body),
        subtitle: Text(
          [
            l.groupMembersCount(group.memberCount),
            if (group.isOwner) l.groupOwnerTag,
          ].join(' · '),
          style: BoLuiType.caption.copyWith(color: c.muted),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

/// BR-GRP-01: a name of 1–40 characters. Opens the new group.
Future<void> createGroup(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final name = await showDialog<String>(
    context: context,
    builder: (_) =>
        GroupNameDialog(title: l.groupsCreate, confirm: l.socialCreate),
  );
  if (name == null || !context.mounted) return;
  final g = await runSocialAction(
    context,
    () => ref.read(groupsActionsProvider).create(name),
    kind: SocialAction.groupCreate,
  );
  if (g != null && context.mounted) await context.pushOnce(Routes.group(g.id));
}

/// BR-GRP-03: ask to join with a code (typed or a scanned QR).
Future<void> joinGroup(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final code = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _JoinSheet(),
  );
  if (code == null || !context.mounted) return;
  final r = await runSocialAction(
    context,
    () => ref.read(groupsActionsProvider).join(code),
    kind: SocialAction.groupJoin,
  );
  if (r != null && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.groupsJoinSent(r.groupName))));
  }
}

/// A name field with the 1–40 rule and a counter.
class GroupNameDialog extends StatefulWidget {
  const GroupNameDialog({
    super.key,
    required this.title,
    required this.confirm,
    this.initial = '',
  });

  final String title;
  final String confirm;
  final String initial;

  @override
  State<GroupNameDialog> createState() => _GroupNameDialogState();
}

class _GroupNameDialogState extends State<GroupNameDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final issue = GroupRules.nameIssue(_c.text);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('group-name'),
        controller: _c,
        autofocus: true,
        maxLength: GroupRules.nameMax,
        maxLengthEnforcement: MaxLengthEnforcement.none,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: l.groupNameLabel,
          errorText: issue == GroupNameIssue.tooLong
              ? l.groupNameTooLong
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const Key('group-name-ok'),
          onPressed: issue == null
              ? () => Navigator.pop(context, _c.text.trim())
              : null,
          child: Text(widget.confirm),
        ),
      ],
    );
  }
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet();

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final code = GroupRules.normalizeCode(raw);
    if (code == null) {
      setState(() => _error = context.l10n.groupsCodeInvalid);
      return;
    }
    Navigator.pop(context, code);
  }

  Future<void> _scan() async {
    final l = context.l10n;
    final raw = await QrScanScreen.scan(
      context,
      title: l.groupsScanTitle,
      hint: l.groupsScanHint,
    );
    if (raw == null || !mounted) return;
    _c.text = GroupRules.normalizeCode(raw) ?? raw;
    _submit(raw);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.only(
        left: BoLuiSpace.m,
        right: BoLuiSpace.m,
        top: BoLuiSpace.m,
        bottom: MediaQuery.viewInsetsOf(context).bottom + BoLuiSpace.m,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.groupsJoin, style: BoLuiType.title),
          const SizedBox(height: BoLuiSpace.s),
          Text(l.groupsJoinHint, style: BoLuiType.body),
          const SizedBox(height: BoLuiSpace.m),
          TextField(
            key: const Key('join-code'),
            controller: _c,
            autofocus: true,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: _submit,
            decoration: InputDecoration(
              hintText: 'GRP-7KQ2',
              errorText: _error,
            ),
          ),
          const SizedBox(height: BoLuiSpace.m),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('join-scan'),
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(l.groupsScan),
                ),
              ),
              const SizedBox(width: BoLuiSpace.s),
              Expanded(
                child: FilledButton(
                  key: const Key('join-send'),
                  onPressed: () => _submit(_c.text),
                  child: Text(l.groupsAskToJoin),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
