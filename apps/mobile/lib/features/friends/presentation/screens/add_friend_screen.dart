import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../domain/entities/friends.dart';
import '../../domain/entities/user_summary.dart';
import '../../domain/rules/friend_code_rules.dart';
import '../providers/friends_providers.dart';
import '../widgets/person_tile.dart';
import 'friends_tab.dart';

/// Add friend (BR-FRD-01): exact username search or a friend code. With
/// [code] (a scanned QR or the `bolui://friend/<code>` link →
/// `/friends/add?code=`) it is a confirm screen (TC-FRD-02).
class AddFriendScreen extends StatelessWidget {
  const AddFriendScreen({super.key, this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final raw = code;
    return Scaffold(
      appBar: AppBar(title: Text(l.friendsAdd)),
      body: OnlineGate(
        child: raw == null
            ? const _SearchBody()
            : _ConfirmCodeBody(code: FriendCodeRules.parse(raw)),
      ),
    );
  }
}

String _sentText(AppLocalizations l, FriendRequest r) => r.isFriendship
    ? l.friendsNowFriends(r.user.name)
    : l.friendsRequestSent(r.user.name);

class _ConfirmCodeBody extends ConsumerStatefulWidget {
  const _ConfirmCodeBody({required this.code});

  final String? code;

  @override
  ConsumerState<_ConfirmCodeBody> createState() => _ConfirmCodeBodyState();
}

class _ConfirmCodeBodyState extends ConsumerState<_ConfirmCodeBody> {
  bool _busy = false;
  FriendRequest? _sent;
  String? _error;

  Future<void> _send() async {
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref.read(friendsActionsProvider).sendToCode(widget.code!);
      if (mounted) setState(() => _sent = r);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = SocialErrors.text(
            l,
            e,
            action: SocialAction.friendRequest,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final code = widget.code;
    if (code == null) {
      return Center(
        child: Text(
          l.friendsCodeInvalid,
          key: const Key('add-friend-invalid'),
          style: BoLuiType.body.copyWith(color: c.muted),
        ),
      );
    }
    final sent = _sent;
    return ListView(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      children: [
        Text(l.friendsConfirmTitle, style: BoLuiType.title),
        const SizedBox(height: BoLuiSpace.s),
        Text(
          l.friendsConfirmBody,
          style: BoLuiType.body.copyWith(color: c.muted),
        ),
        const SizedBox(height: BoLuiSpace.m),
        Card(
          child: ListTile(
            leading: const Icon(Icons.qr_code_2),
            title: Text(l.friendsCodeLabel),
            subtitle: Text(
              code,
              key: const Key('add-friend-code-value'),
              style: BoLuiType.title,
            ),
          ),
        ),
        const SizedBox(height: BoLuiSpace.m),
        if (sent != null) ...[
          PersonTile(user: sent.user),
          Text(
            _sentText(l, sent),
            key: const Key('add-friend-result'),
            style: BoLuiType.body,
          ),
          const SizedBox(height: BoLuiSpace.m),
          OutlinedButton(
            key: const Key('add-friend-done'),
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(l.done),
          ),
        ] else ...[
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: BoLuiSpace.s),
              child: Text(
                _error!,
                key: const Key('add-friend-error'),
                style: BoLuiType.body.copyWith(color: c.danger),
              ),
            ),
          FilledButton(
            key: const Key('add-friend-send-code'),
            onPressed: _busy ? null : _send,
            child: Text(l.friendsSendRequest),
          ),
        ],
      ],
    );
  }
}

class _SearchBody extends ConsumerStatefulWidget {
  const _SearchBody();

  @override
  ConsumerState<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends ConsumerState<_SearchBody> {
  final _username = TextEditingController();
  final _code = TextEditingController();
  bool _searching = false;
  bool _sendingCode = false;
  bool _searched = false;
  UserSummary? _found;
  final _sent = <String, FriendRequest>{};
  String? _searchError;
  String? _codeMessage;

  @override
  void dispose() {
    _username.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final l = context.l10n;
    final u = _username.text.trim();
    if (u.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final found = await ref.read(friendsActionsProvider).find(u);
      if (mounted) {
        setState(() {
          _found = found;
          _searched = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _searchError = SocialErrors.text(l, e));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _sendTo(UserSummary user) async {
    final l = context.l10n;
    final r = await runSocialAction(
      context,
      () => ref.read(friendsActionsProvider).sendToUsername(user.username),
      kind: SocialAction.friendRequest,
      once: ('friend-add', user.id),
    );
    if (r != null && mounted) {
      setState(() => _sent[user.id] = r);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_sentText(l, r))));
    }
  }

  Future<void> _sendCode() async {
    final l = context.l10n;
    final code = FriendCodeRules.parse(_code.text);
    if (code == null) {
      setState(() => _codeMessage = l.friendsCodeInvalid);
      return;
    }
    if (_sendingCode) return;
    _sendingCode = true;
    FocusScope.of(context).unfocus();
    try {
      final r = await ref.read(friendsActionsProvider).sendToCode(code);
      if (mounted) setState(() => _codeMessage = _sentText(l, r));
    } catch (e) {
      if (mounted) {
        setState(
          () => _codeMessage = SocialErrors.text(
            l,
            e,
            action: SocialAction.friendRequest,
          ),
        );
      }
    } finally {
      _sendingCode = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final found = _found;
    return ListView(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      children: [
        Text(l.friendsByUsername, style: BoLuiType.label),
        const SizedBox(height: BoLuiSpace.s),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('add-friend-username'),
                controller: _username,
                autocorrect: false,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  prefixText: '@',
                  hintText: l.friendsUsernameHint,
                ),
              ),
            ),
            const SizedBox(width: BoLuiSpace.s),
            FilledButton(
              key: const Key('add-friend-search'),
              onPressed: _searching ? null : _search,
              child: Text(l.friendsSearch),
            ),
          ],
        ),
        if (_searchError != null)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.s),
            child: Text(
              _searchError!,
              style: BoLuiType.body.copyWith(color: c.danger),
            ),
          ),
        if (_searched && found == null)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.s),
            child: Text(
              l.friendsNoUser,
              key: const Key('add-friend-none'),
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
          ),
        if (found != null)
          Card(
            margin: const EdgeInsets.only(top: BoLuiSpace.s),
            child: PersonTile(
              key: const Key('add-friend-found'),
              user: found,
              trailing: _sent.containsKey(found.id)
                  ? Text(
                      _sent[found.id]!.isFriendship
                          ? l.friendsTag
                          : l.friendsRequested,
                      style: BoLuiType.label.copyWith(color: c.muted),
                    )
                  : FilledButton(
                      key: const Key('add-friend-send'),
                      onPressed: () => _sendTo(found),
                      child: Text(l.friendsAddShort),
                    ),
            ),
          ),
        const SizedBox(height: BoLuiSpace.l),
        Text(l.friendsByCode, style: BoLuiType.label),
        const SizedBox(height: BoLuiSpace.s),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('add-friend-code'),
                controller: _code,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(hintText: l.friendsCodeHint),
              ),
            ),
            const SizedBox(width: BoLuiSpace.s),
            OutlinedButton(
              key: const Key('add-friend-send-typed-code'),
              onPressed: _sendCode,
              child: Text(l.friendsSendShort),
            ),
          ],
        ),
        if (_codeMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.s),
            child: Text(
              _codeMessage!,
              key: const Key('add-friend-code-message'),
              style: BoLuiType.body,
            ),
          ),
        const SizedBox(height: BoLuiSpace.l),
        OutlinedButton.icon(
          key: const Key('add-friend-scan'),
          onPressed: () => scanFriendQr(context),
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l.friendsScan),
        ),
      ],
    );
  }
}
