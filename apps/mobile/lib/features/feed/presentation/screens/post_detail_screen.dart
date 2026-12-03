import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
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
      appBar: AppTopBar(
        title: l.postTitle,
        action: p != null && p.isMine
            ? IconButton(
                key: const Key('post-delete'),
                tooltip: l.delete,
                icon: Icon(
                  PhosphorIconsRegular.trash,
                  color: context.colors.fgNegative,
                ),
                onPressed: () => _delete(context, ref, p),
              )
            : null,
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
              padding: const EdgeInsets.only(bottom: AppSpace.s32),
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
          AsyncValue(:final error?) => SocialErrorView(
            message: error is ApiFailure && error.code == ApiErrorCode.notFound
                ? l.errPostGone
                : SocialErrors.text(l, error),
            onRetry: () => ref.invalidate(postDetailProvider(postId)),
          ),
          _ => ListView(
            physics: const NeverScrollableScrollPhysics(),
            children: const [PostSkeleton()],
          ),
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
    final c = context.colors;
    final reactors = ref.watch(reactorsProvider(postId));
    Widget note(String text) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s8,
      ),
      child: Text(text, style: AppText.body.copyWith(color: c.fgMuted)),
    );
    return Column(
      key: const Key('post-reactors'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          height: 1,
          thickness: 1,
          indent: AppSpace.gutter,
          endIndent: AppSpace.gutter,
          color: c.line,
        ),
        SectionHeader(title: l.postWhoReacted),
        ...switch (reactors) {
          AsyncData(:final value) when value.isEmpty => [
            note(l.postNoReactions),
          ],
          AsyncData(:final value) => [
            for (final r in value)
              ListCell(
                key: Key('reactor-${r.user.id}'),
                media: UserAvatar(
                  name: r.user.name,
                  photoUrl: r.user.avatarUrl,
                ),
                title: r.user.name,
                description: '@${r.user.username}',
                end: Semantics(
                  label: ReactionBar.label(l, r.kind),
                  excludeSemantics: true,
                  child: Text(
                    ReactionBar.emoji(r.kind),
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
          ],
          AsyncValue(:final error?) => [note(SocialErrors.text(l, error))],
          _ => [const SkeletonListCell(), const SkeletonListCell()],
        },
      ],
    );
  }
}
