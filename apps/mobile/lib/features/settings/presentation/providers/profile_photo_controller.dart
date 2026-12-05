import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../posts/domain/entities/post.dart';

/// Me → profile photo: pick, crop to a square, shrink, upload, save; or
/// remove. The state is true while a photo is being prepared, uploaded or
/// removed, so the header shows progress and ignores more taps.
class ProfilePhotoController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Camera or gallery, then [crop]. Returns true when a new photo was
  /// saved, false when the pick or the crop was cancelled or another change
  /// is running. Errors are rethrown for the screen to show.
  Future<bool> change({
    required bool camera,
    required Future<PreparedPhoto?> Function(Uint8List bytes) crop,
  }) async {
    if (state) return false;
    final path = await ref.read(photoPickProvider)(camera: camera);
    if (path == null || !ref.mounted) return false;
    final processor = ref.read(photoProcessorProvider);
    final cropped = await crop(await processor.load(path));
    if (cropped == null || !ref.mounted || state) return false;
    return _busy(() async {
      await ref.read(saveProfilePhotoProvider)(await processor.encode(cropped));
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
