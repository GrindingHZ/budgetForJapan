import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/friends.dart';
import '../../domain/entities/user_summary.dart';
import '../../domain/rules/friend_code_rules.dart';
import '../providers/friends_providers.dart';
import '../widgets/person_tile.dart';
import 'friends_tab.dart';
import '../../../../core/utils/focus.dart';

/// Add friend (BR-FRD-01): exact username search or a friend code. With
/// [code] (a scanned QR or the `bolui://friend/<code>` link →
/// `/friends/add?code=`) it is a confirm screen (TC-FRD-02).
class AddFriendScreen extends StatelessWidget {
  const AddFriendScreen({super.key, this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    final raw = code;
    return Scaffold(
      appBar: const AppTopBar(),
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
    final c = context.colors;
    final code = widget.code;
    if (code == null) {
      return Center(
        child: EmptyState(
          key: const Key('add-friend-invalid'),
          illustration: BoLuiIllustration.scanCode,
          title: l.friendsCodeInvalidTitle,
          body: l.friendsCodeInvalid,
        ),
      );
    }
    final sent = _sent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, AppSpace.s8, 0, AppSpace.s24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                ),
                child: FlowHeader(
                  title: l.friendsConfirmTitle,
                  body: l.friendsConfirmBody,
                ),
              ),
              const SizedBox(height: AppSpace.s24),
              ListCell(
                media: const IconCircle.primary(PhosphorIconsRegular.qrCode),
                title: l.friendsCodeLabel,
                end: Text(
                  code,
                  key: const Key('add-friend-code-value'),
                  style: AppText.money(
                    AppText.headline,
                  ).copyWith(color: c.fg, letterSpacing: 1),
                ),
              ),
              if (sent != null) ...[
                PersonTile(user: sent.user),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                    vertical: AppSpace.s8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsFill.checkCircle,
                        color: c.fgPositive,
                        size: AppSize.iconM,
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(
                          _sentText(l, sent),
                          key: const Key('add-friend-result'),
                          style: AppText.body.copyWith(color: c.fg),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                    vertical: AppSpace.s8,
                  ),
                  child: Text(
                    _error!,
                    key: const Key('add-friend-error'),
                    style: AppText.body.copyWith(color: c.fgNegative),
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s8,
              AppSpace.gutter,
              AppSpace.s16,
            ),
            child: sent != null
                ? SecondaryButton(
                    key: const Key('add-friend-done'),
                    label: l.done,
                    onPressed: () => Navigator.of(context).maybePop(),
                  )
                : PrimaryButton(
                    key: const Key('add-friend-send-code'),
                    label: l.friendsSendRequest,
                    loading: _busy,
                    onPressed: _send,
                  ),
          ),
        ),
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
      showToast(context, _sentText(l, r));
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
    final c = context.colors;
    final found = _found;
    Widget gutter(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: child,
    );
    Widget label(String text) => gutter(
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Text(text, style: AppText.label1.copyWith(color: c.fg)),
      ),
    );
    Widget note(String text, {Key? key, Color? color}) => gutter(
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.s8),
        child: Text(
          text,
          key: key,
          style: AppText.label2.copyWith(color: color ?? c.fgMuted),
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, AppSpace.s8, 0, AppSpace.s32),
      children: [
        gutter(FlowHeader(title: l.friendsAdd, body: l.friendsAddBody)),
        const SizedBox(height: AppSpace.s32),
        label(l.friendsUsernameLabel),
        gutter(
          TextField(
            onTapOutside: unfocusOnTapOutside,
            key: const Key('add-friend-username'),
            controller: _username,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            style: AppText.body.copyWith(color: c.fg),
            decoration: InputDecoration(
              hintText: l.friendsUsernameHint,
              prefixIcon: Padding(
                padding: const EdgeInsets.only(
                  left: AppSpace.s16,
                  right: AppSpace.s4,
                ),
                child: Text(
                  '@',
                  style: AppText.body.copyWith(color: c.fgMuted),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpace.s16),
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      key: const Key('add-friend-search'),
                      tooltip: l.friendsSearch,
                      icon: Icon(
                        PhosphorIconsRegular.magnifyingGlass,
                        color: c.fg,
                      ),
                      onPressed: _search,
                    ),
            ),
          ),
        ),
        if (_searchError != null)
          note(_searchError!, color: c.fgNegative)
        else if (_searched && found == null)
          note(l.friendsNoUser, key: const Key('add-friend-none')),
        if (found != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: PersonTile(
              key: const Key('add-friend-found'),
              user: found,
              trailing: _sent.containsKey(found.id)
                  ? StatusPill(
                      label: _sent[found.id]!.isFriendship
                          ? l.friendsTag
                          : l.friendsRequested,
                      tone: StatusTone.positive,
                    )
                  : PrimaryButton(
                      key: const Key('add-friend-send'),
                      label: l.friendsAddShort,
                      compact: true,
                      expand: false,
                      icon: PhosphorIconsRegular.userPlus,
                      onPressed: () => _sendTo(found),
                    ),
            ),
          ),
        const SizedBox(height: AppSpace.s24),
        label(l.friendsCodeLabel),
        gutter(
          TextField(
            onTapOutside: unfocusOnTapOutside,
            key: const Key('add-friend-code'),
            controller: _code,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _sendCode(),
            style: AppText.money(AppText.body).copyWith(color: c.fg),
            decoration: InputDecoration(
              hintText: l.friendsCodeHint,
              suffixIcon: IconButton(
                key: const Key('add-friend-send-typed-code'),
                tooltip: l.friendsSendShort,
                icon: Icon(PhosphorIconsRegular.paperPlaneRight, color: c.fg),
                onPressed: _sendCode,
              ),
            ),
          ),
        ),
        if (_codeMessage != null)
          note(
            _codeMessage!,
            key: const Key('add-friend-code-message'),
            color: c.fg,
          ),
        const SizedBox(height: AppSpace.s24),
        ListCell.navigation(
          key: const Key('add-friend-scan'),
          media: const IconCircle(PhosphorIconsRegular.scan),
          title: l.friendsScan,
          description: l.friendsScanDesc,
          onTap: () => scanFriendQr(context),
        ),
      ],
    );
  }
}
