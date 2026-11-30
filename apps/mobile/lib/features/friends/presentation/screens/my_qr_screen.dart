import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/social.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../providers/friends_providers.dart';

/// My QR (BR-FRD-01): the `saku://friend/<code>` link, never an email.
class MyQrScreen extends ConsumerWidget {
  const MyQrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = SakuColors.of(context);
    final code = ref.watch(myFriendCodeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.friendsMyQr)),
      body: OnlineGate(
        child: switch (code) {
          AsyncData(:final value) => ListView(
            padding: const EdgeInsets.all(SakuSpace.l),
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(SakuSpace.m),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SakuSpace.cardRadius),
                  ),
                  child: QrImageView(
                    key: const Key('my-qr'),
                    data: value.link,
                    size: 240,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: SakuSpace.m),
              Center(
                child: Text(
                  value.code,
                  key: const Key('my-friend-code'),
                  style: SakuType.title,
                ),
              ),
              const SizedBox(height: SakuSpace.s),
              Text(
                l.friendsMyQrHint,
                textAlign: TextAlign.center,
                style: SakuType.body.copyWith(color: c.muted),
              ),
              const SizedBox(height: SakuSpace.m),
              OutlinedButton.icon(
                key: const Key('my-qr-share'),
                onPressed: () => ref.read(textShareProvider)(value.link),
                icon: const Icon(Icons.share_outlined),
                label: Text(l.share),
              ),
            ],
          ),
          AsyncError(:final error) => SocialErrorView(
            message: SocialErrors.text(l, error),
            onRetry: () => ref.invalidate(myFriendCodeProvider),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}
