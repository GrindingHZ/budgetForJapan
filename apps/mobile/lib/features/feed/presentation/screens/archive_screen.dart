import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/social.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../groups/domain/entities/group.dart';
import '../../../posts/domain/entities/post.dart';
import '../providers/feed_providers.dart';
import '../providers/my_posts_providers.dart';
import '../widgets/my_post_row.dart';

/// Archive (Me → Social): my posts after their 24 hours, newest first and
/// grouped by month, with who saw them and their final reactions. Only I see
/// them now. Tap opens the post; swipe left or the row's options delete it
/// after a confirm sheet.
class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppTopBar(title: context.l10n.archiveTitle),
    body: const OnlineGate(child: _Body()),
  );
}

/// The list as month headers and posts, in order.
sealed class _Item {}

class _Month extends _Item {
  _Month(this.label);
  final String label;
}

class _PostItem extends _Item {
  _PostItem(this.post, {required this.last});
  final Post post;

  /// The last post of its month: no divider under it.
  final bool last;
}

List<_Item> _byMonth(List<Post> posts, DateTime now) {
  final out = <_Item>[];
  YearMonth? current;
  for (final (i, p) in posts.indexed) {
    final m = YearMonth.ofInstant(p.createdAt);
    if (m != current) {
      current = m;
      out.add(_Month(DateLabels.monthName(m, now: now)));
    }
    final next = i + 1 < posts.length ? posts[i + 1] : null;
    out.add(
      _PostItem(
        p,
        last: next == null || YearMonth.ofInstant(next.createdAt) != m,
      ),
    );
  }
  return out;
}

class _Body extends ConsumerWidget {
  const _Body();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final posts = ref.watch(archiveControllerProvider);
    final ctrl = ref.read(archiveControllerProvider.notifier);
    final now = ref.watch(clockProvider).now();
    final groupNames = <String, String>{
      for (final g
          in ref.watch(myGroupsProvider).value ?? const <GroupSummary>[])
        g.id: g.name,
    };

    Future<void> refresh() async {
      try {
        await ctrl.refresh();
      } catch (e) {
        if (!context.mounted) return;
        showToast(context, SocialErrors.text(l, e), error: true);
      }
    }

    final s = posts.value;
    if (s == null) {
      return switch (posts) {
        AsyncValue(:final error?) => SocialErrorView(
          key: const Key('archive-error'),
          title: l.archiveLoadFailed,
          message: SocialErrors.text(l, error),
          error: error,
          onRetry: () => ref.invalidate(archiveControllerProvider),
        ),
        _ => ListView(
          key: const Key('archive-loading'),
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            MyPostSkeleton(),
            MyPostSkeleton(),
            MyPostSkeleton(),
          ],
        ),
      };
    }
    if (s.posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            EmptyState(
              key: const Key('archive-empty'),
              illustration: BoLuiIllustration.history,
              title: l.archiveEmptyTitle,
              body: l.archiveEmptyBody,
            ),
          ],
        ),
      );
    }
    final items = _byMonth(s.posts, now);
    final extra = s.hasMore || s.moreError != null ? 1 : 0;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.builder(
        key: const Key('archive-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        itemCount: items.length + extra,
        itemBuilder: (context, i) {
          if (i >= items.length) {
            if (s.moreError != null) {
              return Padding(
                padding: const EdgeInsets.all(AppSpace.s16),
                child: Center(
                  child: SecondaryButton(
                    key: const Key('archive-more-retry'),
                    label: l.socialRetry,
                    compact: true,
                    expand: false,
                    onPressed: ctrl.loadMore,
                  ),
                ),
              );
            }
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ctrl.loadMore();
            });
            return const MyPostSkeleton();
          }
          return switch (items[i]) {
            _Month(:final label) => SectionHeader(title: label),
            _PostItem(post: final p, :final last) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Dismissible(
                  key: ValueKey('my-post-swipe-${p.id}'),
                  direction: DismissDirection.endToStart,
                  background: const _DeleteBackground(),
                  confirmDismiss: (_) => _delete(context, ref, p),
                  child: MyPostRow(
                    post: p,
                    audience: audienceLabel(l, p.audience, groupNames),
                    date: DateLabels.dayTime(
                      p.createdAt.millisecondsSinceEpoch,
                      now: now,
                    ),
                    onTap: () => context.pushOnce(Routes.post(p.id)),
                    onMore: () => _options(context, ref, p),
                  ),
                ),
                if (!last)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: AppSpace.gutter + AppSize.media + AppSpace.s12,
                    endIndent: AppSpace.gutter,
                    color: c.line,
                  ),
              ],
            ),
          };
        },
      ),
    );
  }

  /// "Friends, Housemates PJ, 1 group you left": the audience in words. A
  /// group I have left since is counted, not named (its name is not mine to
  /// know any more).
  static String audienceLabel(
    AppLocalizations l,
    PostAudience? a,
    Map<String, String> groupNames,
  ) {
    if (a == null) return '';
    final known = [for (final id in a.groupIds) ?groupNames[id]];
    final left = a.groupIds.length - known.length;
    return [
      if (a.friends) l.socialFriends,
      ...known,
      if (left > 0) l.myPostsGroupsLeft(left),
    ].join(', ');
  }

  /// View or delete, as a sheet.
  Future<void> _options(BuildContext context, WidgetRef ref, Post p) async {
    final l = context.l10n;
    final choice = await showAppBottomSheet<String>(
      context: context,
      title: l.myPostsOptions,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListCell(
            key: const Key('my-post-view'),
            media: const IconCircle(PhosphorIconsRegular.eye),
            title: sheet.l10n.myPostsView,
            onTap: () => Navigator.pop(sheet, 'view'),
          ),
          ListCell.destructive(
            key: const Key('my-post-delete'),
            media: const IconCircle(PhosphorIconsRegular.trash),
            title: sheet.l10n.myPostsDelete,
            onTap: () => Navigator.pop(sheet, 'delete'),
          ),
          const SizedBox(height: AppSpace.s8),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'view':
        await context.pushOnce<void>(Routes.post(p.id));
      case 'delete':
        await _delete(context, ref, p);
    }
  }

  /// Confirm sheet, then delete everywhere. True when deleted.
  Future<bool> _delete(BuildContext context, WidgetRef ref, Post p) async {
    final l = context.l10n;
    if (!await confirmDeletePost(context)) return false;
    if (!context.mounted) return false;
    final ok = await runSocialAction(
      context,
      () async {
        await ref.read(postDeleterProvider)(p.id);
        return true;
      },
      kind: SocialAction.post,
      success: l.postDeleted,
      once: 'delete-${p.id}',
    );
    return ok == true;
  }
}

/// "Delete this post?" as a sheet: it disappears for everyone, the payment
/// stays. True when confirmed.
Future<bool> confirmDeletePost(BuildContext context) async {
  final l = context.l10n;
  final ok = await showAppBottomSheet<bool>(
    context: context,
    title: l.postDeleteTitle,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.postDeleteBody,
            style: AppText.body.copyWith(color: sheet.colors.fgMuted),
          ),
          const SizedBox(height: AppSpace.s24),
          SecondaryButton(
            key: const Key('my-post-delete-confirm'),
            label: l.delete,
            destructive: true,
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

/// What a swipe to the left uncovers: red with a bin and Delete.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.fgNegative,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                PhosphorIconsRegular.trash,
                color: Colors.white,
                size: AppSize.iconM,
              ),
              const SizedBox(width: AppSpace.s8),
              Text(
                context.l10n.delete,
                style: AppText.headline.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
