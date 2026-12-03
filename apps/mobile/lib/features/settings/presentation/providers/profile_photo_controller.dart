import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';

/// Me → profile photo: pick, square and shrink, upload, save; or remove.
/// The state is true while a photo is being prepared, uploaded or removed,
/// so the header shows progress and ignores more taps.
class ProfilePhotoController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Camera or gallery. Returns true when a new photo was saved, false when
  /// the pick was cancelled or another change is running. Errors are
  /// rethrown for the screen to show.
  Future<bool> change({required bool camera}) async {
    if (state) return false;
    final path = await ref.read(photoPickProvider)(camera: camera);
    if (path == null || !ref.mounted) return false;
    return _busy(() async {
      final photo = await ref.read(photoProcessorProvider).prepareAvatar(path);
      await ref.read(saveProfilePhotoProvider)(photo);
    });
  }

  /// Back to initials. True when removed.
  Future<bool> remove() async {
    if (state) return false;
    return _busy(() => ref.read(removeProfilePhotoProvider)());
  }

  Future<bool> _busy(Future<void> Function() work) async {
    state = true;
    try {
      await work();
      return true;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

final profilePhotoControllerProvider =
    NotifierProvider<ProfilePhotoController, bool>(ProfilePhotoController.new);
