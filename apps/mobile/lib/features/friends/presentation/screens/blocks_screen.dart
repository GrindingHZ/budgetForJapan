import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../providers/friends_providers.dart';
import '../widgets/person_tile.dart';

/// The people I blocked (BR-FRD-04), with Unblock.
class BlocksScreen extends ConsumerWidget {
  const BlocksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final blocks = ref.watch(blocksProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.friendsBlockedTitle)),
      body: OnlineGate(
        child: switch (blocks) {
          AsyncData(:final value) when value.isEmpty => Center(
            child: Text(
              l.friendsBlockedEmpty,
              key: const Key('blocks-empty'),
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
          ),
          AsyncData(:final value) => ListView(
            children: [
              for (final b in value)
                PersonTile(
                  key: Key('blocked-${b.user.id}'),
                  user: b.user,
                  trailing: TextButton(
                    key: Key('unblock-${b.user.id}'),
                    onPressed: () => runSocialAction(
                      context,
                      () => ref.read(friendsActionsProvider).unblock(b.user.id),
                      once: ('unblock', b.user.id),
                      success: l.friendsUnblocked(b.user.name),
                    ),
                    child: Text(l.friendsUnblock),
                  ),
                ),
            ],
          ),
          AsyncError(:final error) => SocialErrorView(
            message: SocialErrors.text(l, error),
            onRetry: () => ref.invalidate(blocksProvider),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}
