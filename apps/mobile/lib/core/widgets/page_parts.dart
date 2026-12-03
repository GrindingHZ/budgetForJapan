import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'ui/ui.dart';
import 'user_avatar.dart';

/// The big bold title at the top of a list page, under the top bar.
class LargeTitle extends StatelessWidget {
  const LargeTitle(this.title, {super.key, this.body});

  final String title;

  /// Muted text under the title.
  final String? body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
            child: Text(title, style: AppText.title1.copyWith(color: c.fg)),
          ),
          if (body != null) ...[
            const SizedBox(height: AppSpace.s8),
            Text(body!, style: AppText.body.copyWith(color: c.fgMuted)),
          ],
        ],
      ),
    );
  }
}

/// A how-to row whose body is never cut short (battery, Autostart, Force
/// stop): icon circle, title, full body, an optional text action under it.
class GuideTile extends StatelessWidget {
  const GuideTile({
    super.key,
    required this.media,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final Widget media;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          media,
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.headline.copyWith(color: c.fg)),
                const SizedBox(height: AppSpace.s2),
                Text(body, style: AppText.label2.copyWith(color: c.fgMuted)),
                if (actionLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s4),
                    // Lines the button's label up with the body text.
                    child: Transform.translate(
                      offset: const Offset(-AppSpace.s16, 0),
                      child: TertiaryButton(
                        label: actionLabel!,
                        compact: true,
                        onPressed: onAction,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The user's photo, or their initial on the primary wash; a person icon
/// when signed out.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.size = 64,
    this.photoUrl,
  });

  /// Null when signed out.
  final String? name;
  final double size;

  /// The profile photo link; the initial shows while it loads or fails.
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = name?.trim() ?? '';
    final initial = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: name == null ? c.bgAlternate : c.bgPrimaryWash,
        shape: BoxShape.circle,
      ),
      child: name == null
          ? Icon(PhosphorIconsRegular.user, size: size * 0.45, color: c.fgMuted)
          : Text(
              n.isEmpty ? '?' : n.characters.first.toUpperCase(),
              style: AppText.title2.copyWith(
                color: c.fgPrimary,
                fontSize: size * 0.42,
                height: 1,
              ),
            ),
    );
    return ExcludeSemantics(
      child: name == null
          ? initial
          : AvatarPhoto(url: photoUrl, size: size, fallback: initial),
    );
  }
}

/// "Sign out of BoLui?" (BR-ACC-07). Calm and neutral: signing out keeps the
/// phone's data, so the action is a grey pill, not a red or green one.
Future<bool> confirmSignOut(BuildContext context) async {
  final l = context.l10n;
  final ok = await showAppBottomSheet<bool>(
    context: context,
    title: l.accountSignOutTitle,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.accountSignOutBody,
            style: AppText.body.copyWith(color: sheet.colors.fgMuted),
          ),
          const SizedBox(height: AppSpace.s24),
          SecondaryButton(
            key: const Key('account-sign-out-confirm'),
            label: l.accountSignOut,
            onPressed: () => Navigator.pop(sheet, true),
          ),
          const SizedBox(height: AppSpace.s4),
          TertiaryButton(
            label: l.cancel,
            expand: true,
            onPressed: () => Navigator.pop(sheet),
          ),
        ],
      ),
    ),
  );
  return ok == true;
}
