import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/social.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/qr_scan_screen.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/group.dart';
import '../../domain/rules/group_rules.dart';
import '../providers/groups_providers.dart';
import '../../../../core/utils/focus.dart';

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
    final c = context.colors;
    final groups = ref.watch(myGroupsProvider);
    final count = groups.value?.length ?? 0;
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
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s16,
              AppSpace.gutter,
              AppSpace.s8,
            ),
            child: ButtonPair(
              primary: PrimaryButton(
                key: const Key('groups-create'),
                label: l.groupsCreate,
                onPressed: () => createGroup(context, ref),
              ),
              secondary: SecondaryButton(
                key: const Key('groups-join'),
                label: l.groupsJoin,
                onPressed: () => joinGroup(context, ref),
              ),
            ),
          ),
          if (groups.hasValue && count > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s24,
                AppSpace.gutter,
                AppSpace.s8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.groupsYours,
                        style: AppText.title3.copyWith(color: c.fg),
                      ),
                    ),
                  ),
                  Text(
                    l.groupsCount(count, GroupRules.maxGroups),
                    style: AppText.label2.copyWith(color: c.fgMuted),
                  ),
                ],
              ),
            ),
          ...switch (groups) {
            AsyncData(:final value) when value.isEmpty => [
              EmptyState(
                key: const Key('groups-empty'),
                illustration: BoLuiIllustration.groups,
                title: l.groupsEmptyTitle,
                body: l.groupsEmpty,
              ),
            ],
            AsyncData(:final value) => [
              for (final g in value) _GroupTile(group: g),
            ],
            AsyncValue(:final error?) => [
              SocialErrorView(
                message: SocialErrors.text(l, error),
                error: error,
                onRetry: () => ref.invalidate(myGroupsProvider),
              ),
            ],
            _ => [
              const SizedBox(height: AppSpace.s24),
              const SkeletonListCell(),
              const SkeletonListCell(),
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
    return ListCell.navigation(
      key: Key('group-${group.id}'),
      onTap: () => context.pushOnce(Routes.group(group.id)),
      media: const IconCircle(PhosphorIconsRegular.usersThree),
      title: group.name,
      description: [
        l.groupMembersCount(group.memberCount),
        if (group.isOwner) l.groupOwnerTag,
      ].join(' · '),
    );
  }
}

/// BR-GRP-01: a name of 1–40 characters. Opens the new group.
Future<void> createGroup(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final name = await GroupNameScreen.open(
    context,
    title: l.groupsCreate,
    body: l.groupsCreateBody,
    confirm: l.socialCreate,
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
  final code = await Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const JoinGroupScreen(),
    ),
  );
  if (code == null || !context.mounted) return;
  final r = await runSocialAction(
    context,
    () => ref.read(groupsActionsProvider).join(code),
    kind: SocialAction.groupJoin,
  );
  if (r != null && context.mounted) {
    showToast(context, l.groupsJoinSent(r.groupName));
  }
}

/// Create or rename (flow screen): the name with the 1–40 rule and a
/// counter. Pops with the trimmed name.
class GroupNameScreen extends StatefulWidget {
  const GroupNameScreen({
    super.key,
    required this.title,
    required this.confirm,
    this.body,
    this.initial = '',
  });

  final String title;
  final String? body;
  final String confirm;
  final String initial;

  static Future<String?> open(
    BuildContext context, {
    required String title,
    required String confirm,
    String? body,
    String initial = '',
  }) => Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => GroupNameScreen(
        title: title,
        body: body,
        confirm: confirm,
        initial: initial,
      ),
    ),
  );

  @override
  State<GroupNameScreen> createState() => _GroupNameScreenState();
}

class _GroupNameScreenState extends State<GroupNameScreen> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final issue = GroupRules.nameIssue(_c.text);
    void submit() => Navigator.pop(context, _c.text.trim());
    return FlowScaffold(
      title: widget.title,
      body: widget.body,
      bottom: PrimaryButton(
        key: const Key('group-name-ok'),
        label: widget.confirm,
        onPressed: issue == null ? submit : null,
      ),
      children: [
        Text(l.groupNameLabel, style: AppText.label1.copyWith(color: c.fg)),
        const SizedBox(height: AppSpace.s8),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          key: const Key('group-name'),
          controller: _c,
          autofocus: true,
          maxLength: GroupRules.nameMax,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (issue == null) submit();
          },
          style: AppText.body.copyWith(color: c.fg),
          decoration: InputDecoration(
            errorText: issue == GroupNameIssue.tooLong
                ? l.groupNameTooLong
                : null,
          ),
        ),
      ],
    );
  }
}

/// Join group (flow screen): a typed code or a scanned QR. Pops with the
/// normalised code.
class JoinGroupScreen extends StatefulWidget {
  const JoinGroupScreen({super.key});

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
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
    final c = context.colors;
    return FlowScaffold(
      title: l.groupsJoin,
      body: l.groupsJoinHint,
      bottom: PrimaryButton(
        key: const Key('join-send'),
        label: l.groupsAskToJoin,
        onPressed: () => _submit(_c.text),
      ),
      children: [
        Text(l.groupCodeLabel, style: AppText.label1.copyWith(color: c.fg)),
        const SizedBox(height: AppSpace.s8),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          key: const Key('join-code'),
          controller: _c,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.go,
          onSubmitted: _submit,
          style: AppText.money(
            AppText.body,
          ).copyWith(color: c.fg, letterSpacing: 1),
          decoration: InputDecoration(hintText: 'GRP-7KQ2', errorText: _error),
        ),
        const SizedBox(height: AppSpace.s24),
        SecondaryButton(
          key: const Key('join-scan'),
          label: l.groupsScanTitle,
          icon: PhosphorIconsRegular.scan,
          onPressed: _scan,
        ),
      ],
    );
  }
}
