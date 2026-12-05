import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/media/photo_cropper.dart';
import '../../../../core/media/photo_viewer.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../posts/domain/entities/post.dart';
import '../../../posts/domain/rules/share_rules.dart';
import '../../../posts/domain/usecases/share_payment.dart';
import '../providers/me_providers.dart';
import '../providers/profile_photo_controller.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Me (ui-direction.md): the profile hub. Who is signed in and a few numbers,
/// then what people come here for, by weight: Insights, my post archive, Settings,
/// then the rest. Friends and groups open from the numbers and the Social
/// tab. The avatar opens the profile photo sheet.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile = ref.watch(signedInProfileProvider);
    final me = profile.value;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + AppSpace.s16,
          bottom: AppSpace.s32,
        ),
        children: [
          if (profile.isLoading)
            const SkeletonListCell()
          else
            _ProfileHeader(
              name: me?.displayName,
              username: me?.username,
              photoUrl: me?.avatarUrl,
            ),
          const _Stats(),
          const SizedBox(height: AppSpace.s16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: PromoCard(
              key: const Key('me-insights'),
              title: l.insights,
              body: l.meInsightsCardBody,
              actionLabel: l.meInsightsAction,
              illustration: BoLuiIllustration.insight,
              onAction: () => context.push(Routes.insights),
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          if (ref.watch(onlineFeaturesEnabledProvider)) ...[
            SectionHeader(title: l.meSocialSection),
            SettingsLink(
              key: const Key('me-archive'),
              icon: PhosphorIconsRegular.archive,
              title: l.archiveTitle,
              description: l.archiveRowBody,
              route: Routes.archive,
            ),
          ],
          SectionHeader(title: l.meAppSection),
          SettingsLink(
            key: const Key('me-settings'),
            icon: PhosphorIconsRegular.gear,
            title: l.settingsTitle,
            description: l.meSettingsBody,
            route: Routes.settings,
          ),
          SettingsLink(
            key: const Key('me-privacy'),
            icon: PhosphorIconsRegular.shieldCheck,
            title: l.settingsPrivacy,
            route: Routes.privacy,
          ),
          SettingsLink(
            key: const Key('me-about'),
            icon: PhosphorIconsRegular.info,
            title: l.settingsAboutApp,
            route: Routes.about,
          ),
          if (me != null)
            // Signing out keeps the phone's data: a plain row, not a red one.
            ListCell(
              key: const Key('me-sign-out'),
              media: const IconCircle(PhosphorIconsRegular.signOut),
              title: l.accountSignOut,
              onTap: () async {
                if (!await confirmSignOut(context)) return;
                await ref.read(signOutProvider)();
              },
            ),
        ],
      ),
    );
  }
}

/// Avatar, display name and @username; opens Account. The avatar opens the
/// profile photo sheet. Signed out: Sign in.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.username,
    required this.photoUrl,
  });

  final String? name;
  final String? username;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final signedIn = name != null;
    final row = Row(
      children: [
        if (signedIn)
          _EditableAvatar(name: name!, photoUrl: photoUrl)
        else
          const ProfileAvatar(name: null),
        const SizedBox(width: AppSpace.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name ?? l.meSignedOut,
                style: AppText.title2.copyWith(color: c.fg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                signedIn ? '@${username ?? ''}' : l.meSignedOutBody,
                style: AppText.body.copyWith(color: c.fgMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (signedIn)
          Icon(
            PhosphorIconsRegular.caretRight,
            size: AppSize.iconS + 4,
            color: c.fgMuted,
          ),
      ],
    );
    const padding = EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.s8,
      AppSpace.gutter,
      AppSpace.s16,
    );
    if (!signedIn) {
      return Padding(
        key: const Key('me-profile'),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row,
            const SizedBox(height: AppSpace.s16),
            PrimaryButton(
              key: const Key('me-sign-in'),
              label: l.accountSignIn,
              onPressed: () => context.push(Routes.signIn),
            ),
          ],
        ),
      );
    }
    return Semantics(
      button: true,
      child: InkWell(
        key: const Key('me-profile'),
        onTap: () => context.push(Routes.account),
        child: Padding(padding: padding, child: row),
      ),
    );
  }
}

/// Payments this month, friends and groups; each opens its screen.
class _Stats extends ConsumerWidget {
  const _Stats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final payments = ref.watch(mePaymentsThisMonthProvider).value;
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final friends = ref.watch(meFriendsCountProvider).value;
    final groups = ref.watch(meGroupsCountProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: AppCard(
        style: AppCardStyle.filled,
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Stat(
                key: const Key('me-stat-payments'),
                value: payments,
                label: l.meStatPayments,
                onTap: () => context.go(Routes.activity),
              ),
              if (online) ...[
                const _StatDivider(),
                _Stat(
                  key: const Key('me-stat-friends'),
                  value: friends,
                  label: l.socialFriends,
                  onTap: () => context.go(Routes.socialTab('friends')),
                ),
                const _StatDivider(),
                _Stat(
                  key: const Key('me-stat-groups'),
                  value: groups,
                  label: l.socialGroups,
                  onTap: () => context.go(Routes.socialTab('groups')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final int? value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s12,
            vertical: AppSpace.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value?.toString() ?? '–',
                style: AppText.money(AppText.title2).copyWith(color: c.fg),
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                label,
                maxLines: 2,
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
    child: VerticalDivider(width: 1, thickness: 1, color: context.colors.line),
  );
}

/// The header avatar with a camera badge: opens Choose photo, Take photo and
/// Remove photo. While a photo uploads it shows a spinner and ignores taps.
class _EditableAvatar extends ConsumerWidget {
  const _EditableAvatar({required this.name, required this.photoUrl});

  final String name;
  final String? photoUrl;

  static const _size = 64.0;
  static const _badge = 24.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final busy = ref.watch(profilePhotoControllerProvider);
    return Semantics(
      button: true,
      label: busy ? l.profilePhotoUploading : l.profilePhotoChange,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('me-avatar'),
        behavior: HitTestBehavior.opaque,
        // While busy the tap is swallowed, not passed to the row (Account).
        onTap: busy ? () {} : () => _openSheet(context, ref),
        child: SizedBox.square(
          dimension: _size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileAvatar(name: name, photoUrl: photoUrl, size: _size),
              if (busy)
                Positioned.fill(
                  child: DecoratedBox(
                    key: const Key('me-avatar-busy'),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(AppSpace.s16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: _badge + 4,
                  height: _badge + 4,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.bg,
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    width: _badge,
                    height: _badge,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.bgPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsFill.camera,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSheet(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final hasPhoto = photoUrl != null;
    final choice = await showProfilePhotoSheet(context, hasPhoto: hasPhoto);
    if (choice == null || !context.mounted) return;
    if (choice == ProfilePhotoChoice.view) {
      await showPhotoViewer(context, image: NetworkImage(photoUrl!));
      return;
    }
    final ctrl = ref.read(profilePhotoControllerProvider.notifier);
    final cropper = ref.read(photoCropProvider);
    Future<PreparedPhoto?> crop(Uint8List bytes) =>
        cropper(context, bytes, const [CropShape.avatar]);
    try {
      final done = switch (choice) {
        ProfilePhotoChoice.choose => await ctrl.change(
          camera: false,
          crop: crop,
        ),
        ProfilePhotoChoice.take => await ctrl.change(camera: true, crop: crop),
        ProfilePhotoChoice.remove => await ctrl.remove(),
        ProfilePhotoChoice.view => false,
      };
      if (!done || !context.mounted) return;
      showToast(
        context,
        choice == ProfilePhotoChoice.remove
            ? l.profilePhotoRemoved
            : l.profilePhotoSaved,
      );
    } catch (e) {
      if (!context.mounted) return;
      showToast(context, profilePhotoError(l, e), error: true);
    }
  }
}

enum ProfilePhotoChoice { view, choose, take, remove }

/// Profile photo: View photo (when one is set), Choose photo, Take photo,
/// and Remove photo (when one is set).
Future<ProfilePhotoChoice?> showProfilePhotoSheet(
  BuildContext context, {
  required bool hasPhoto,
}) {
  final l = context.l10n;
  return showAppBottomSheet<ProfilePhotoChoice>(
    context: context,
    title: l.profilePhotoTitle,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            0,
            AppSpace.gutter,
            AppSpace.s8,
          ),
          child: Text(
            l.profilePhotoBody,
            style: AppText.body.copyWith(color: sheet.colors.fgMuted),
          ),
        ),
        if (hasPhoto)
          ListCell(
            key: const Key('profile-photo-view'),
            media: const IconCircle(PhosphorIconsRegular.userFocus),
            title: l.profilePhotoView,
            onTap: () => Navigator.pop(sheet, ProfilePhotoChoice.view),
          ),
        ListCell(
          key: const Key('profile-photo-choose'),
          media: const IconCircle(PhosphorIconsRegular.image),
          title: l.profilePhotoChoose,
          onTap: () => Navigator.pop(sheet, ProfilePhotoChoice.choose),
        ),
        ListCell(
          key: const Key('profile-photo-take'),
          media: const IconCircle(PhosphorIconsRegular.camera),
          title: l.profilePhotoTake,
          onTap: () => Navigator.pop(sheet, ProfilePhotoChoice.take),
        ),
        if (hasPhoto)
          ListCell.destructive(
            key: const Key('profile-photo-remove'),
            media: const IconCircle(PhosphorIconsRegular.trash),
            title: l.profilePhotoRemove,
            onTap: () => Navigator.pop(sheet, ProfilePhotoChoice.remove),
          ),
        const SizedBox(height: AppSpace.s8),
      ],
    ),
  );
}

/// The text of a profile photo failure, in the social errors' words.
String profilePhotoError(AppLocalizations l, Object e) {
  if (e is ValidationFailure) {
    return e.message == ShareIssue.photoTooLarge.name
        ? l.errPhotoTooLarge
        : l.sharePhotoFailed;
  }
  if (e is NetworkFailure && e.code == SharePayment.photoUploadFailed) {
    return l.profilePhotoUploadFailed;
  }
  return SocialErrors.text(l, e);
}
