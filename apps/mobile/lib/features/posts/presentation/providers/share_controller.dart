import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../domain/entities/post.dart';
import '../../domain/rules/share_rules.dart';
import '../../domain/usecases/share_payment.dart';

/// The Share sheet draft (BR-PST-01..04).
class ShareDraft {
  const ShareDraft({
    required this.postId,
    this.friends = true,
    this.groupIds = const {},
    this.caption = '',
    this.photo,
    this.photoBusy = false,
    this.photoError,
    this.uploadedPhotoKey,
    this.posting = false,
    this.error,
    this.posted,
  });

  /// UUID v7 made once per draft: a second tap sends the same post (TR-API-02).
  final String postId;
  final bool friends;
  final Set<String> groupIds;
  final String caption;
  final PreparedPhoto? photo;
  final bool photoBusy;

  /// A failure of picking or shrinking the photo.
  final Object? photoError;
  final String? uploadedPhotoKey;
  final bool posting;
  final Object? error;
  final Post? posted;

  PostAudience get audience =>
      PostAudience(friends: friends, groupIds: groupIds.toList()..sort());

  int get captionLength => ShareRules.captionLength(caption);

  List<ShareIssue> issues({required bool ownTransfer}) => ShareRules.issues(
    ownTransfer: ownTransfer,
    audience: audience,
    caption: caption,
    photoBytes: photo?.sizeBytes,
  );

  bool canPost({required bool ownTransfer}) =>
      !posting && !photoBusy && issues(ownTransfer: ownTransfer).isEmpty;

  static const _keep = Object();

  ShareDraft copyWith({
    bool? friends,
    Set<String>? groupIds,
    String? caption,
    Object? photo = _keep,
    bool? photoBusy,
    Object? photoError = _keep,
    Object? uploadedPhotoKey = _keep,
    bool? posting,
    Object? error = _keep,
    Object? posted = _keep,
  }) => ShareDraft(
    postId: postId,
    friends: friends ?? this.friends,
    groupIds: groupIds ?? this.groupIds,
    caption: caption ?? this.caption,
    photo: identical(photo, _keep) ? this.photo : photo as PreparedPhoto?,
    photoBusy: photoBusy ?? this.photoBusy,
    photoError: identical(photoError, _keep) ? this.photoError : photoError,
    uploadedPhotoKey: identical(uploadedPhotoKey, _keep)
        ? this.uploadedPhotoKey
        : uploadedPhotoKey as String?,
    posting: posting ?? this.posting,
    error: identical(error, _keep) ? this.error : error,
    posted: identical(posted, _keep) ? this.posted : posted as Post?,
  );
}

/// The Share sheet of one payment.
class ShareController extends Notifier<ShareDraft> {
  ShareController(this.paymentId);

  final String paymentId;

  @override
  ShareDraft build() =>
      ShareDraft(postId: ref.read(idGeneratorProvider).newId());

  void toggleFriends() => state = state.copyWith(friends: !state.friends);

  void toggleGroup(String id) {
    final next = {...state.groupIds};
    if (!next.remove(id)) next.add(id);
    state = state.copyWith(groupIds: next);
  }

  void setCaption(String v) => state = state.copyWith(caption: v);

  /// Camera or gallery, then [crop] to a post shape and shrink (BR-PST-03).
  Future<void> pickPhoto({
    required bool camera,
    required Future<PreparedPhoto?> Function(Uint8List bytes) crop,
  }) async {
    state = state.copyWith(photoBusy: true, photoError: null);
    try {
      final path = await ref.read(photoPickProvider)(camera: camera);
      if (!ref.mounted) return;
      if (path == null) {
        state = state.copyWith(photoBusy: false);
        return;
      }
      final processor = ref.read(photoProcessorProvider);
      final cropped = await crop(await processor.load(path));
      if (!ref.mounted) return;
      if (cropped == null) {
        state = state.copyWith(photoBusy: false);
        return;
      }
      final photo = await processor.encode(cropped);
      if (!ref.mounted) return;
      state = state.copyWith(
        photo: photo,
        photoBusy: false,
        uploadedPhotoKey: null,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(photoBusy: false, photoError: e);
    }
  }

  void removePhoto() =>
      state = state.copyWith(photo: null, uploadedPhotoKey: null);

  /// Posts. True when the post was made.
  Future<bool> post(Payment payment) async {
    if (!state.canPost(ownTransfer: payment.ownTransfer)) return false;
    state = state.copyWith(posting: true, error: null);
    try {
      final draft = state;
      final post = await ref.read(sharePaymentProvider)(
        ShareRequest(
          postId: draft.postId,
          paymentId: payment.id,
          ownTransfer: payment.ownTransfer,
          audience: draft.audience,
          caption: draft.caption,
          photo: draft.photo,
          uploadedPhotoKey: draft.uploadedPhotoKey,
        ),
        onPhotoUploaded: (key) {
          if (ref.mounted) state = state.copyWith(uploadedPhotoKey: key);
        },
      );
      if (!ref.mounted) return true;
      state = state.copyWith(posting: false, posted: post);
      return true;
    } on Failure catch (f) {
      if (ref.mounted) state = state.copyWith(posting: false, error: f);
      return false;
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(
          posting: false,
          error: UnexpectedFailure(e.runtimeType.toString()),
        );
      }
      return false;
    }
  }
}

final shareControllerProvider = NotifierProvider.autoDispose
    .family<ShareController, ShareDraft, String>(ShareController.new);

/// The payment being shared, live.
final sharedPaymentProvider = StreamProvider.autoDispose
    .family<Payment?, String>(
      (ref, id) => ref.watch(paymentRepositoryProvider).watchById(id),
    );

/// The posts already made from a payment on this phone (BR-PST-05 links),
/// so the Share sheet can say it was shared before.
final sharedPostIdsProvider = FutureProvider.autoDispose
    .family<List<String>, String>(
      (ref, paymentId) =>
          ref.read(postLinksRepositoryProvider).postIdsOf(paymentId),
    );
