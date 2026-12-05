import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/share_payment.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/media/photo_cropper.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/rules/share_rules.dart';
import '../providers/share_controller.dart';
import '../../../../core/utils/focus.dart';

/// The Share sheet (spec 10.1, BR-PST-01..04): a preview of the snapshot
/// (exact amount, shop, category, Spent/Received, date; never the raw text),
/// an optional photo, a caption of up to 280 characters and the audience.
class ShareSheetScreen extends ConsumerWidget {
  const ShareSheetScreen({super.key, required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final payment = ref.watch(sharedPaymentProvider(paymentId));
    // Only the share form scrolls its title; the other states keep it fixed.
    Widget titled(Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s8,
            AppSpace.gutter,
            0,
          ),
          child: FlowHeader(title: l.sharePaymentTitle),
        ),
        Expanded(child: child),
      ],
    );
    return Scaffold(
      appBar: const AppTopBar(nav: TopBarNav.close),
      body: !ref.watch(onlineFeaturesEnabledProvider)
          ? titled(const SignInPrompt())
          : switch (payment) {
              AsyncData(value: final p?) => _ShareBody(payment: p),
              AsyncData() => titled(
                EmptyState(
                  icon: PhosphorIconsRegular.receipt,
                  title: l.paymentNotFound,
                ),
              ),
              AsyncValue(hasError: true) => titled(
                EmptyState(
                  icon: PhosphorIconsRegular.warningCircle,
                  title: l.loadFailed,
                ),
              ),
              _ => titled(
                const Padding(
                  padding: EdgeInsets.all(AppSpace.gutter),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 220, height: 16),
                      SizedBox(height: AppSpace.s24),
                      Skeleton(height: 64, radius: AppRadius.card),
                    ],
                  ),
                ),
              ),
            },
    );
  }
}

class _ShareBody extends ConsumerWidget {
  const _ShareBody({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final p = payment;
    final provider = shareControllerProvider(p.id);
    final draft = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    final groups = ref.watch(myGroupsProvider);
    final issues = draft.issues(ownTransfer: p.ownTransfer);

    Future<void> post() async {
      final ok = await ctrl.post(p);
      if (!ok || !context.mounted) return;
      showToast(context, l.sharePosted, icon: PhosphorIconsFill.checkCircle);
      await Navigator.of(context).maybePop();
    }

    Widget gutter(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: child,
    );
    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s24,
        AppSpace.gutter,
        AppSpace.s8,
      ),
      child: Text(text, style: AppText.label1.copyWith(color: c.fg)),
    );
    Widget alert(String text, Key key) => gutter(
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.s8),
        child: Text(
          text,
          key: key,
          style: AppText.label2.copyWith(color: c.fgNegative),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, AppSpace.s8, 0, AppSpace.s24),
            children: [
              gutter(
                FlowHeader(title: l.sharePaymentTitle, body: l.shareSheetBody),
              ),
              const SizedBox(height: AppSpace.s24),
              gutter(SnapshotPreview(payment: p)),
              if (!p.ownTransfer) _AlreadyShared(paymentId: p.id),
              if (p.ownTransfer)
                gutter(
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          PhosphorIconsFill.warningCircle,
                          color: c.fgNegative,
                          size: AppSize.iconM,
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Expanded(
                          child: Text(
                            l.shareOwnTransfer,
                            key: const Key('share-own-transfer'),
                            style: AppText.body.copyWith(color: c.fgNegative),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                label(l.sharePhoto),
                gutter(_PhotoPicker(paymentId: p.id)),
                label(l.shareCaption),
                gutter(
                  TextField(
                    onTapOutside: unfocusOnTapOutside,
                    key: const Key('share-caption'),
                    maxLines: 4,
                    minLines: 2,
                    maxLength: ShareRules.captionMax,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: ctrl.setCaption,
                    style: AppText.body.copyWith(color: c.fg),
                    decoration: InputDecoration(
                      hintText: l.shareCaptionHint,
                      errorText: issues.contains(ShareIssue.captionTooLong)
                          ? l.shareCaptionTooLong(ShareRules.captionMax)
                          : null,
                    ),
                  ),
                ),
                SectionHeader(title: l.shareAudience),
                gutter(
                  Text(
                    l.shareVisibleFor,
                    key: const Key('share-visible-for'),
                    style: AppText.label2.copyWith(color: c.fgMuted),
                  ),
                ),
                ListCell.toggle(
                  key: const Key('share-friends'),
                  media: const IconCircle(PhosphorIconsRegular.users),
                  title: l.socialFriends,
                  value: draft.friends,
                  onChanged: (_) => ctrl.toggleFriends(),
                ),
                for (final g in groups.value ?? const [])
                  ListCell.toggle(
                    key: Key('share-group-${g.id}'),
                    media: const IconCircle(PhosphorIconsRegular.usersThree),
                    title: g.name,
                    description: l.groupMembersCount(g.memberCount),
                    value: draft.groupIds.contains(g.id),
                    onChanged: (_) => ctrl.toggleGroup(g.id),
                  ),
                if (issues.contains(ShareIssue.noAudience))
                  alert(l.shareNoAudience, const Key('share-no-audience')),
                if (draft.error != null)
                  alert(_errorText(l, draft.error!), const Key('share-error')),
              ],
            ],
          ),
        ),
        if (!p.ownTransfer)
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
                key: const Key('share-post'),
                label: l.sharePost,
                loading: draft.posting,
                onPressed: draft.canPost(ownTransfer: p.ownTransfer)
                    ? post
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  static String _errorText(AppLocalizations l, Object e) {
    if (e is ValidationFailure && e.message == ShareIssue.photoTooLarge.name) {
      return l.errPhotoTooLarge;
    }
    if (e is NetworkFailure && e.code == SharePayment.photoUploadFailed) {
      return l.errPhotoUpload;
    }
    return SocialErrors.text(l, e, action: SocialAction.post);
  }
}

/// The post preview: the payment cell friends will see (BR-PST-02). No raw
/// text.
class SnapshotPreview extends ConsumerWidget {
  const SnapshotPreview({super.key, required this.payment});

  final Payment payment;

  static final _date = DateFormat('d MMM yyyy', 'en_US');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final p = payment;
    final category = ref.watch(categoryMapProvider)[p.categoryId];
    final received = p.type == PaymentType.received;
    final tint = colorFromHex(category?.colorHex ?? Uncategorized.colorHex);
    final muted = AppText.label2.copyWith(color: c.fgMuted);
    return DecoratedBox(
      key: const Key('share-preview'),
      decoration: BoxDecoration(
        color: c.bgAlternate,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s12),
        // Like the post: the shop gets the room (2 lines), the end column
        // is only as wide as the amount.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconCircle.category(
              CategoryIcons.of(category?.canonicalId),
              tint: tint,
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.counterpartyName.isEmpty
                        ? l.unknownShop
                        : p.counterpartyName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headline.copyWith(color: c.fg),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          category?.name ?? l.uncategorized,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        ),
                      ),
                      Text(' · ', style: muted),
                      Flexible(
                        child: Text(
                          _date.format(Myt.wallOfMs(p.paidAt)),
                          key: const Key('share-date'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.money(muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Money.signed(p.amount, received: received),
                  key: const Key('share-amount'),
                  style: AppText.money(
                    AppText.headline,
                  ).copyWith(color: received ? c.fgPositive : c.fg),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(received ? l.received : l.spent, style: muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPicker extends ConsumerWidget {
  const _PhotoPicker({required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final provider = shareControllerProvider(paymentId);
    final draft = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    final photo = draft.photo;
    if (draft.photoBusy) {
      return AspectRatio(
        aspectRatio: CropShape.portrait.aspect,
        child: const Skeleton(radius: AppRadius.card),
      );
    }
    if (photo != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: AspectRatio(
              aspectRatio: photo.height == 0
                  ? CropShape.portrait.aspect
                  : photo.width / photo.height,
              child: Image.memory(
                Uint8List.fromList(photo.bytes),
                key: const Key('share-photo'),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: c.bgAlternate,
                  child: Icon(
                    PhosphorIconsRegular.imageBroken,
                    color: c.fgMuted,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: AppSpace.s4,
            right: AppSpace.s4,
            child: IconButton(
              key: const Key('share-photo-remove'),
              tooltip: l.shareRemovePhoto,
              onPressed: ctrl.removePhoto,
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.55),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(PhosphorIconsRegular.x, size: AppSize.iconS + 4),
            ),
          ),
        ],
      );
    }
    final cropper = ref.read(photoCropProvider);
    void pick({required bool camera}) => ctrl.pickPhoto(
      camera: camera,
      crop: (bytes) => cropper(context, bytes, CropShape.post),
    );
    final err = draft.photoError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ButtonPair(
          primary: SecondaryButton(
            key: const Key('share-camera'),
            label: l.shareCamera,
            icon: PhosphorIconsRegular.camera,
            onPressed: () => pick(camera: true),
          ),
          secondary: SecondaryButton(
            key: const Key('share-gallery'),
            label: l.shareGallery,
            icon: PhosphorIconsRegular.image,
            onPressed: () => pick(camera: false),
          ),
        ),
        if (err != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Text(
              err is ValidationFailure &&
                      err.message == ShareIssue.photoTooLarge.name
                  ? l.errPhotoTooLarge
                  : l.sharePhotoFailed,
              key: const Key('share-photo-error'),
              style: AppText.label2.copyWith(color: c.fgNegative),
            ),
          ),
      ],
    );
  }
}

/// BR-PST-05: a payment posted before says so, with a link to that post, so
/// it is not posted twice by mistake.
class _AlreadyShared extends ConsumerWidget {
  const _AlreadyShared({required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(sharedPostIdsProvider(paymentId)).value;
    if (ids == null || ids.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s16,
        AppSpace.gutter,
        0,
      ),
      child: Row(
        key: const Key('share-already-shared'),
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(
                  label: l.shareAlreadyShared,
                  tone: StatusTone.positive,
                  icon: PhosphorIconsFill.checkCircle,
                ),
                const SizedBox(height: AppSpace.s6),
                Text(
                  l.shareAlreadySharedBody,
                  style: AppText.label2.copyWith(color: c.fgMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          TertiaryButton(
            key: const Key('share-view-post'),
            label: l.shareViewPost,
            expand: false,
            compact: true,
            onPressed: () => context.push(Routes.post(ids.last)),
          ),
        ],
      ),
    );
  }
}
