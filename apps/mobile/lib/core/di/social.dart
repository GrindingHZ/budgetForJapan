import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/auth/domain/usecases/change_profile_photo.dart';
import '../../features/auth/presentation/providers/session_controller.dart';
import '../../features/friends/data/datasources/remote/friends_remote.dart';
import '../../features/friends/data/repositories/friends_repository_impl.dart';
import '../../features/friends/domain/repositories/friends_repository.dart';
import '../../features/groups/data/datasources/remote/groups_remote.dart';
import '../../features/groups/data/repositories/groups_repository_impl.dart';
import '../../features/groups/domain/entities/group.dart';
import '../../features/groups/domain/repositories/groups_repository.dart';
import '../../features/leaderboard/data/datasources/remote/leaderboard_remote.dart';
import '../../features/leaderboard/data/repositories/leaderboard_repository_impl.dart';
import '../../features/leaderboard/domain/repositories/leaderboard_repository.dart';
import '../../features/posts/data/datasources/local/post_links_store.dart';
import '../../features/posts/data/datasources/remote/photo_upload_remote.dart';
import '../../features/posts/data/datasources/remote/posts_remote.dart';
import '../../features/posts/data/repositories/posts_repository_impl.dart';
import '../../features/posts/data/services/photo_processor_impl.dart';
import '../../features/posts/domain/entities/post.dart';
import '../../features/posts/domain/repositories/posts_repository.dart';
import '../../features/posts/domain/rules/share_rules.dart';
import '../../features/posts/domain/usecases/share_payment.dart';
import '../../features/sync/domain/usecases/sync_engine.dart';
import '../media/photo_cropper.dart';
import '../network/api_client.dart';
import 'providers.dart';
import 'repositories.dart';
import 'session.dart';

/// Composition root of the social features: friends, groups, leaderboard,
/// posts and feed (spec 7, 8). Each provider is typed as its domain
/// interface; tests override them.

final friendsRepositoryProvider = Provider<FriendsRepository>(
  (ref) => FriendsRepositoryImpl(FriendsRemote(ref.watch(apiDioProvider))),
);

final groupsRepositoryProvider = Provider<GroupsRepository>(
  (ref) => GroupsRepositoryImpl(GroupsRemote(ref.watch(apiDioProvider))),
);

/// One group with its members (members only; 404 otherwise). The group
/// screen and its leaderboard share it.
final groupDetailProvider = FutureProvider.autoDispose
    .family<GroupDetail, String>(
      (ref, id) => ref.watch(groupsRepositoryProvider).group(id),
    );

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) =>
      LeaderboardRepositoryImpl(LeaderboardRemote(ref.watch(apiDioProvider))),
);

final postsRepositoryProvider = Provider<PostsRepository>(
  (ref) => PostsRepositoryImpl(PostsRemote(ref.watch(apiDioProvider))),
);

/// TR-MED-01: the pre-signed upload has its own dio (no BoLui auth headers).
final uploadDioProvider = Provider<Dio>((ref) {
  final dio = PresignedPhotoUploader.buildDio();
  ref.onDispose(dio.close);
  return dio;
});

final photoUploaderProvider = Provider<PhotoUploader>(
  (ref) => PresignedPhotoUploader(ref.watch(uploadDioProvider)),
);

final photoProcessorProvider = Provider<PhotoProcessor>(
  (ref) => const CompressPhotoProcessor(),
);

/// BR-PST-05: the posts made from each payment on this phone.
final postLinksRepositoryProvider = Provider<PostLinksRepository>(
  (ref) => PrefsPostLinks(ref.watch(prefsProvider)),
);

/// TC-PST-02: "push now" through the sync engine.
final paymentPusherProvider = Provider<PaymentPusher>(
  (ref) => _EnginePusher(ref),
);

class _EnginePusher implements PaymentPusher {
  _EnginePusher(this._ref);

  final Ref _ref;

  @override
  Future<bool> pushNow() async {
    final report = await _ref.read(syncEngineProvider).run();
    return report.outcome == SyncOutcome.ok;
  }

  @override
  Future<bool> isSynced(String paymentId) async =>
      (await _ref.read(paymentRepositoryProvider).byId(paymentId))?.synced ??
      false;
}

final sharePaymentProvider = Provider<SharePayment>(
  (ref) => SharePayment(
    posts: ref.watch(postsRepositoryProvider),
    uploader: ref.watch(photoUploaderProvider),
    pusher: ref.watch(paymentPusherProvider),
    links: ref.watch(postLinksRepositoryProvider),
  ),
);

/// Profile photo upload and save (same pre-signed flow as post photos).
final changeProfilePhotoProvider = Provider<ChangeProfilePhoto>(
  (ref) => ChangeProfilePhoto(
    account: ref.watch(accountRepositoryProvider),
    uploader: ref.watch(photoUploaderProvider),
  ),
);

/// Picks a photo from the camera or the gallery (BR-PST-03). Returns the
/// file path, or null when cancelled.
typedef PhotoPick = Future<String?> Function({required bool camera});

final photoPickProvider = Provider<PhotoPick>(
  (ref) => ({required bool camera}) async {
    // Room for the cropper to zoom before the 1080 px output goes soft.
    final f = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400,
      maxHeight: 2400,
    );
    return f?.path;
  },
);

/// Lets the user crop [bytes] (a loaded photo) to one of [shapes]. Returns
/// the crop as PNG at the shape's size, or null when cancelled.
typedef PhotoCrop =
    Future<PreparedPhoto?> Function(
      BuildContext context,
      Uint8List bytes,
      List<CropShape> shapes,
    );

final photoCropProvider = Provider<PhotoCrop>(
  (ref) => (context, bytes, shapes) async {
    final out = await showPhotoCropper(context, bytes: bytes, shapes: shapes);
    if (out == null) return null;
    return PreparedPhoto(
      bytes: out.png,
      contentType: ShareRules.png,
      width: out.width,
      height: out.height,
    );
  },
);

/// Opens the Android share sheet with [text] (group code).
final textShareProvider = Provider<Future<void> Function(String text)>(
  (ref) => (text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  },
);

/// The signed-in user's id (null signed out), to tell "me" among members.
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(sessionControllerProvider.select((s) => s.me?.id)),
);

/// My groups (Groups tab, Share sheet audience chips). Refresh with
/// `ref.invalidate(myGroupsProvider)`.
final myGroupsProvider = FutureProvider<List<GroupSummary>>((ref) async {
  if (!ref.watch(onlineFeaturesEnabledProvider)) return const [];
  return ref.watch(groupsRepositoryProvider).myGroups();
});
