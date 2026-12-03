import '../entities/post.dart';

/// Why a post cannot be made yet (BR-PST-01..04).
enum ShareIssue {
  /// BR-PST-01: own transfers are not shared.
  ownTransfer,

  /// BR-PST-04: no audience.
  noAudience,

  /// BR-PST-03: over 280 characters.
  captionTooLong,

  /// BR-PST-03: over 5 MB after shrinking.
  photoTooLarge,
}

abstract final class ShareRules {
  static const captionMax = 280;

  /// BR-PST-03: the long side after shrinking.
  static const photoMaxEdge = 1600;

  /// BR-PST-03 / TR-MED-01: 5 MB.
  static const photoMaxBytes = 5 * 1024 * 1024;

  static const jpeg = 'image/jpeg';
  static const png = 'image/png';

  /// The caption length as the server counts it (UTF-16 code units).
  static int captionLength(String caption) => caption.length;

  static bool captionTooLong(String caption) =>
      captionLength(caption) > captionMax;

  /// Every reason the draft cannot be posted, in a fixed order.
  static List<ShareIssue> issues({
    required bool ownTransfer,
    required PostAudience audience,
    required String caption,
    int? photoBytes,
  }) => [
    if (ownTransfer) ShareIssue.ownTransfer,
    if (audience.isEmpty) ShareIssue.noAudience,
    if (captionTooLong(caption)) ShareIssue.captionTooLong,
    if (photoBytes != null && photoBytes > photoMaxBytes)
      ShareIssue.photoTooLarge,
  ];

  /// The size to shrink a [width] x [height] photo to so its long side is at
  /// most [photoMaxEdge], keeping the aspect ratio. Smaller photos keep their
  /// size. Rounded down, so the encoder (which keeps the aspect ratio by the
  /// smaller scale) never goes over the edge.
  static (int, int) targetSize(int width, int height) {
    final long = width > height ? width : height;
    if (long <= photoMaxEdge || long == 0) return (width, height);
    int fit(int v) {
      final r = v * photoMaxEdge ~/ long;
      return r < 1 ? 1 : r;
    }

    return (fit(width), fit(height));
  }

  static bool fitsEdge(int width, int height) =>
      width <= photoMaxEdge && height <= photoMaxEdge;

  /// A profile photo is a square of at most this many px: sharp at the
  /// largest avatar on a 3x screen, small enough to load fast in lists.
  static const avatarEdge = 512;

  /// The centre square of a [width] x [height] photo: its left and top
  /// offsets and its side.
  static ({int left, int top, int side}) centreSquare(int width, int height) {
    final side = width < height ? width : height;
    return (left: (width - side) ~/ 2, top: (height - side) ~/ 2, side: side);
  }

  /// The side of the saved avatar for a square of [side] px: never larger
  /// than [avatarEdge], never scaled up.
  static int avatarSide(int side) =>
      side < 1 ? 1 : (side > avatarEdge ? avatarEdge : side);
}
