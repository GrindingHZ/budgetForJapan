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

  /// BR-PST-03: the longest side a photo may have (the crops are smaller).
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

  static bool fitsEdge(int width, int height) =>
      width <= photoMaxEdge && height <= photoMaxEdge;
}
