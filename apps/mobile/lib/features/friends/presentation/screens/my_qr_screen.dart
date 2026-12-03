import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../providers/friends_providers.dart';

/// My QR (BR-FRD-01): the `bolui://friend/<code>` link, never an email.
class MyQrScreen extends ConsumerWidget {
  const MyQrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final code = ref.watch(myFriendCodeProvider);
    final me = ref.watch(signedInProfileProvider).value;
    return Scaffold(
      appBar: AppTopBar(title: l.friendsMyQr),
      body: OnlineGate(
        child: switch (code) {
          AsyncData(:final value) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    AppSpace.s16,
                    AppSpace.gutter,
                    AppSpace.s24,
                  ),
                  children: [
                    Center(
                      child: _QrCard(
                        name: me?.displayName,
                        username: me?.username,
                        photoUrl: me?.avatarUrl,
                        link: value.link,
                        code: value.code,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s24),
                    Text(
                      l.friendsMyQrHint,
                      textAlign: TextAlign.center,
                      style: AppText.label2.copyWith(color: c.fgMuted),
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
                  child: PrimaryButton(
                    key: const Key('my-qr-share'),
                    label: l.share,
                    icon: PhosphorIconsRegular.shareNetwork,
                    onPressed: () => ref.read(textShareProvider)(value.link),
                  ),
                ),
              ),
            ],
          ),
          AsyncValue(:final error?) => SocialErrorView(
            message: SocialErrors.text(l, error),
            error: error,
            onRetry: () => ref.invalidate(myFriendCodeProvider),
          ),
          _ => const Center(
            child: Skeleton(width: 280, height: 360, radius: AppRadius.r24),
          ),
        },
      ),
    );
  }
}

/// White in both themes so any camera reads the code; light-theme text.
class _QrCard extends StatelessWidget {
  const _QrCard({
    required this.name,
    required this.username,
    this.photoUrl,
    required this.link,
    required this.code,
  });

  final String? name;
  final String? username;
  final String? photoUrl;
  final String link;
  final String code;

  @override
  Widget build(BuildContext context) {
    final ink = BoLuiColors.light;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s24,
        AppSpace.s24,
        AppSpace.s24,
        AppSpace.s16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        border: dark ? null : Border.all(color: ink.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (name != null) ...[
            Theme(
              data: Theme.of(context).copyWith(extensions: [ink]),
              child: UserAvatar(name: name!, photoUrl: photoUrl, radius: 28),
            ),
            const SizedBox(height: AppSpace.s12),
            Text(
              name!,
              textAlign: TextAlign.center,
              style: AppText.title3.copyWith(color: ink.fg),
            ),
            if (username != null)
              Text(
                '@$username',
                textAlign: TextAlign.center,
                style: AppText.label2.copyWith(color: ink.fgMuted),
              ),
            const SizedBox(height: AppSpace.s16),
          ],
          SizedBox.square(
            dimension: 232,
            child: QrImageView(
              key: const Key('my-qr'),
              data: link,
              padding: EdgeInsets.zero,
              backgroundColor: Colors.white,
              eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: ink.fg),
              dataModuleStyle: QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: ink.fg,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          Text(
            code,
            key: const Key('my-friend-code'),
            style: AppText.money(
              AppText.headline,
            ).copyWith(color: ink.fg, letterSpacing: 2),
          ),
        ],
      ),
    );
  }
}
