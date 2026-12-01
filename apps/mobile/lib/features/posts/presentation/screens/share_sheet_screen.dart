import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/rules/share_rules.dart';
import '../providers/share_controller.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(l.sharePaymentTitle)),
      body: OnlineGate(
        child: switch (payment) {
          AsyncData(value: final p?) => _ShareBody(payment: p),
          AsyncData() => Center(child: Text(l.paymentNotFound)),
          AsyncError() => Center(child: Text(l.loadFailed)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _ShareBody extends ConsumerWidget {
  const _ShareBody({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final p = payment;
    final provider = shareControllerProvider(p.id);
    final draft = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    final groups = ref.watch(myGroupsProvider);
    final issues = draft.issues(ownTransfer: p.ownTransfer);

    Future<void> post() async {
      final ok = await ctrl.post(p);
      if (!ok || !context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.sharePosted)));
      await Navigator.of(context).maybePop();
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(BoLuiSpace.m),
            children: [
              SnapshotPreview(payment: p),
              if (p.ownTransfer)
                Padding(
                  padding: const EdgeInsets.only(top: BoLuiSpace.m),
                  child: Text(
                    l.shareOwnTransfer,
                    key: const Key('share-own-transfer'),
                    style: BoLuiType.body.copyWith(color: c.danger),
                  ),
                )
              else ...[
                const SizedBox(height: BoLuiSpace.m),
                _PhotoPicker(paymentId: p.id),
                const SizedBox(height: BoLuiSpace.m),
                TextField(
                  key: const Key('share-caption'),
                  maxLines: 3,
                  minLines: 1,
                  maxLength: ShareRules.captionMax,
                  maxLengthEnforcement: MaxLengthEnforcement.none,
                  onChanged: ctrl.setCaption,
                  decoration: InputDecoration(
                    labelText: l.shareCaption,
                    errorText: issues.contains(ShareIssue.captionTooLong)
                        ? l.shareCaptionTooLong(ShareRules.captionMax)
                        : null,
                  ),
                ),
                const SizedBox(height: BoLuiSpace.m),
                Text(l.shareAudience, style: BoLuiType.label),
                const SizedBox(height: BoLuiSpace.s),
                Wrap(
                  spacing: BoLuiSpace.s,
                  runSpacing: BoLuiSpace.s,
                  children: [
                    FilterChip(
                      key: const Key('share-friends'),
                      label: Text(l.socialFriends),
                      selected: draft.friends,
                      onSelected: (_) => ctrl.toggleFriends(),
                    ),
                    for (final g in groups.value ?? const [])
                      FilterChip(
                        key: Key('share-group-${g.id}'),
                        label: Text(g.name),
                        selected: draft.groupIds.contains(g.id),
                        onSelected: (_) => ctrl.toggleGroup(g.id),
                      ),
                  ],
                ),
                if (issues.contains(ShareIssue.noAudience))
                  Padding(
                    padding: const EdgeInsets.only(top: BoLuiSpace.s),
                    child: Text(
                      l.shareNoAudience,
                      key: const Key('share-no-audience'),
                      style: BoLuiType.caption.copyWith(color: c.danger),
                    ),
                  ),
                if (draft.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BoLuiSpace.m),
                    child: Text(
                      _errorText(l, draft.error!),
                      key: const Key('share-error'),
                      style: BoLuiType.body.copyWith(color: c.danger),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (!p.ownTransfer)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('share-post'),
                  onPressed: draft.canPost(ownTransfer: p.ownTransfer)
                      ? post
                      : null,
                  child: draft.posting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l.sharePost),
                ),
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
    return SocialErrors.text(l, e, action: SocialAction.post);
  }
}

/// The post preview: what friends will see (BR-PST-02). No raw text.
class SnapshotPreview extends ConsumerWidget {
  const SnapshotPreview({super.key, required this.payment});

  final Payment payment;

  static final _date = DateFormat('d MMM yyyy', 'en_US');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final p = payment;
    final category = ref.watch(categoryMapProvider)[p.categoryId];
    final received = p.type == PaymentType.received;
    return Card(
      key: const Key('share-preview'),
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Money.signed(p.amount, received: received),
              key: const Key('share-amount'),
              style: BoLuiType.display.copyWith(
                color: received ? c.received : c.spent,
              ),
            ),
            const SizedBox(height: BoLuiSpace.xs),
            Text(
              p.counterpartyName.isEmpty ? l.unknownShop : p.counterpartyName,
              style: BoLuiType.title,
            ),
            const SizedBox(height: BoLuiSpace.s),
            Wrap(
              spacing: BoLuiSpace.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  avatar: CategoryDot(category: category),
                  label: Text(category?.name ?? l.uncategorized),
                ),
                Text(
                  received ? l.received : l.spent,
                  style: BoLuiType.label.copyWith(color: c.muted),
                ),
                Text(
                  _date.format(Myt.wallOfMs(p.paidAt)),
                  key: const Key('share-date'),
                  style: BoLuiType.label.copyWith(color: c.muted),
                ),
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
    final c = BoLuiColors.of(context);
    final provider = shareControllerProvider(paymentId);
    final draft = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    final photo = draft.photo;
    if (draft.photoBusy) {
      return const AspectRatio(
        aspectRatio: 4 / 3,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (photo != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(
                Uint8List.fromList(photo.bytes),
                key: const Key('share-photo'),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: c.surfaceVariant,
                  child: Icon(Icons.broken_image_outlined, color: c.muted),
                ),
              ),
            ),
          ),
          Positioned(
            top: BoLuiSpace.s,
            right: BoLuiSpace.s,
            child: IconButton.filledTonal(
              key: const Key('share-photo-remove'),
              tooltip: l.shareRemovePhoto,
              onPressed: ctrl.removePhoto,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      );
    }
    final err = draft.photoError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.sharePhoto, style: BoLuiType.label),
        const SizedBox(height: BoLuiSpace.s),
        Row(
          children: [
            OutlinedButton.icon(
              key: const Key('share-camera'),
              onPressed: () => ctrl.pickPhoto(camera: true),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l.shareCamera),
            ),
            const SizedBox(width: BoLuiSpace.s),
            OutlinedButton.icon(
              key: const Key('share-gallery'),
              onPressed: () => ctrl.pickPhoto(camera: false),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l.shareGallery),
            ),
          ],
        ),
        if (err != null)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.s),
            child: Text(
              err is ValidationFailure &&
                      err.message == ShareIssue.photoTooLarge.name
                  ? l.errPhotoTooLarge
                  : l.sharePhotoFailed,
              key: const Key('share-photo-error'),
              style: BoLuiType.caption.copyWith(color: c.danger),
            ),
          ),
      ],
    );
  }
}
