import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../posts/domain/entities/post.dart';
import '../providers/feed_providers.dart';
import '../widgets/post_card.dart';

/// One post (`/posts/:id`, deep link `bolui://post/<id>`). The author can
/// delete it and see who reacted (BR-PST-05, BR-REA-02).
class PostDetailScreen extends ConsumerWidget {
  const PostDetailScreen({super.key, required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final post = ref.watch(postDetailProvider(postId));
    final p = post.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.postTitle),
        actions: [
          if (p != null && p.isMine)
            IconButton(
              key: const Key('post-delete'),
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, p),
            ),
        ],
      ),
      body: OnlineGate(
        child: switch (post) {
          AsyncValue(:final value?) => RefreshIndicator(
            onRefresh: () async {
              ref.read(reactionOverridesProvider.notifier).clear();
              ref.invalidate(postDetailProvider(postId));
              ref.invalidate(reactorsProvider(postId));
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: BoLuiSpace.xl),
              children: [
                PostCard(
                  post: value,
                  onPhotoError: () =>
                      ref.invalidate(postDetailProvider(postId)),
                ),
                if (value.isMine) _Reactors(postId: value.id),
              ],
            ),
          ),
          AsyncError(:final error) => SocialErrorView(
            message: error is ApiFailure && error.code == ApiErrorCode.notFound
                ? l.errPostGone
                : SocialErrors.text(l, error),
            onRetry: () => ref.invalidate(postDetailProvider(postId)),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Post p) async {
    final l = context.l10n;
    final navigator = Navigator.of(context);
    if (!await confirmSocial(
      context,
      title: l.postDeleteTitle,
      body: l.postDeleteBody,
      confirm: l.delete,
      danger: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    final ok = await runSocialAction(
      context,
      () async {
        await ref.read(postDeleterProvider)(p.id);
        return true;
      },
      kind: SocialAction.post,
      success: l.postDeleted,
    );
    if (ok == true) await navigator.maybePop();
  }
}

class _Reactors extends ConsumerWidget {
  const _Reactors({required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final reactors = ref.watch(reactorsProvider(postId));
    return Card(
      key: const Key('post-reactors'),
      margin: const EdgeInsets.symmetric(horizontal: BoLuiSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.xs,
            ),
            child: Text(
              l.postWhoReacted,
              style: BoLuiType.label.copyWith(color: c.muted),
            ),
          ),
          ...switch (reactors) {
            AsyncData(:final value) when value.isEmpty => [
              Padding(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                child: Text(
                  l.postNoReactions,
                  style: BoLuiType.body.copyWith(color: c.muted),
                ),
              ),
            ],
            AsyncData(:final value) => [
              for (final r in value)
                ListTile(
                  key: Key('reactor-${r.user.id}'),
                  leading: UserAvatar(name: r.user.name),
                  title: Text(r.user.name, style: BoLuiType.body),
                  subtitle: Text(
                    '@${r.user.username}',
                    style: BoLuiType.caption.copyWith(color: c.muted),
                  ),
                  trailing: Text(
                    ReactionBar.label(l, r.kind),
                    style: BoLuiType.label.copyWith(color: c.primary),
                  ),
                ),
            ],
            AsyncError(:final error) => [
              Padding(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                child: Text(SocialErrors.text(l, error)),
              ),
            ],
            _ => [
              const Padding(
                padding: EdgeInsets.all(BoLuiSpace.m),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }
}
