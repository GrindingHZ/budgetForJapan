import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/friends_providers.dart';
import '../widgets/person_tile.dart';

/// The people I blocked (BR-FRD-04), with Unblock.
class BlocksScreen extends ConsumerWidget {
  const BlocksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final blocks = ref.watch(blocksProvider);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s8,
        AppSpace.gutter,
        AppSpace.s16,
      ),
      child: Semantics(
        header: true,
        child: Text(
          l.friendsBlockedTitle,
          style: AppText.title1.copyWith(color: c.fg),
        ),
      ),
    );
    return Scaffold(
      appBar: const AppTopBar(),
      body: OnlineGate(
        child: switch (blocks) {
          AsyncData(:final value) when value.isEmpty => ListView(
            children: [
              header,
              EmptyState(
                key: const Key('blocks-empty'),
                illustration: BoLuiIllustration.privacy,
                title: l.friendsBlockedEmptyTitle,
                body: l.friendsBlockedEmpty,
              ),
            ],
          ),
          AsyncData(:final value) => ListView(
            padding: const EdgeInsets.only(bottom: AppSpace.s32),
            children: [
              header,
              for (final b in value)
                PersonTile(
                  key: Key('blocked-${b.user.id}'),
                  user: b.user,
                  trailing: SecondaryButton(
                    key: Key('unblock-${b.user.id}'),
                    label: l.friendsUnblock,
                    compact: true,
                    expand: false,
                    onPressed: () => runSocialAction(
                      context,
                      () => ref.read(friendsActionsProvider).unblock(b.user.id),
                      once: ('unblock', b.user.id),
                      success: l.friendsUnblocked(b.user.name),
                    ),
                  ),
                ),
            ],
          ),
          AsyncValue(:final error?) => SocialErrorView(
            message: SocialErrors.text(l, error),
            error: error,
            onRetry: () => ref.invalidate(blocksProvider),
          ),
          _ => ListView(
            physics: const NeverScrollableScrollPhysics(),
            children: [
              header,
              const SkeletonListCell(),
              const SkeletonListCell(),
            ],
          ),
        },
      ),
    );
  }
}
