import 'package:decimal/decimal.dart';

import '../../../friends/domain/entities/user_summary.dart';
import '../../../payments/domain/entities/payment_type.dart';

/// BR-REA-01: the fixed set of reactions.
enum ReactionKind {
  like,
  wow,
  same,
  ouch,
  smart;

  String get wire => name;

  static ReactionKind? fromWire(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// A count per reaction (BR-REA-02).
class ReactionCounts {
  const ReactionCounts([this.counts = const {}]);

  final Map<ReactionKind, int> counts;

  int of(ReactionKind k) => counts[k] ?? 0;

  int get total => counts.values.fold(0, (a, b) => a + b);

  ReactionCounts add(ReactionKind k, int delta) {
    final next = {...counts};
    final v = (next[k] ?? 0) + delta;
    next[k] = v < 0 ? 0 : v;
    return ReactionCounts(next);
  }

  @override
  bool operator ==(Object other) =>
      other is ReactionCounts &&
      ReactionKind.values.every((k) => other.of(k) == of(k));

  @override
  int get hashCode => Object.hashAll(ReactionKind.values.map(of));

  @override
  String toString() =>
      'ReactionCounts(${ReactionKind.values.map((k) => '${k.name}:${of(k)}').join(' ')})';
}

/// The reactions of one post as the viewer sees them.
class ReactionState {
  const ReactionState({required this.counts, this.mine});

  final ReactionCounts counts;
  final ReactionKind? mine;

  @override
  bool operator ==(Object other) =>
      other is ReactionState && other.counts == counts && other.mine == mine;

  @override
  int get hashCode => Object.hash(counts, mine);

  @override
  String toString() => 'ReactionState($counts, mine: ${mine?.name})';
}

/// BR-PST-04: Friends, any of my groups, or both. At least one.
class PostAudience {
  const PostAudience({required this.friends, this.groupIds = const []});

  final bool friends;
  final List<String> groupIds;

  bool get isEmpty => !friends && groupIds.isEmpty;
}

/// A post: a snapshot of a payment (BR-PST-02/05). It never holds the raw
/// notification text.
class Post {
  const Post({
    required this.id,
    required this.author,
    required this.isMine,
    this.paymentId,
    required this.amount,
    required this.currency,
    required this.type,
    required this.counterpartyName,
    this.categoryName,
    this.categoryCanonicalId,
    this.colorHex,
    required this.paidOn,
    this.caption,
    this.photoUrl,
    this.audience,
    required this.reactions,
    required this.createdAt,
    DateTime? visibleUntil,
  }) : _visibleUntil = visibleUntil;

  final String id;
  final UserSummary author;
  final bool isMine;

  /// Only for my own posts.
  final String? paymentId;
  final Decimal amount;
  final String currency;
  final PaymentType type;
  final String counterpartyName;
  final String? categoryName;
  final String? categoryCanonicalId;
  final String? colorHex;

  /// The payment date in MYT, `YYYY-MM-DD` (no time, BR-PST-02).
  final String paidOn;
  final String? caption;

  /// A 60-minute link, or null (TR-FED-02).
  final String? photoUrl;

  /// Only for my own posts.
  final PostAudience? audience;
  final ReactionState reactions;
  final DateTime createdAt;
  final DateTime? _visibleUntil;

  /// Others see the post until then (24 hours, then the author's archive).
  DateTime get visibleUntil =>
      _visibleUntil ??
      createdAt.add(const Duration(hours: PostRules.visibleHours));

  Post withReactions(ReactionState r) => Post(
    id: id,
    author: author,
    isMine: isMine,
    paymentId: paymentId,
    amount: amount,
    currency: currency,
    type: type,
    counterpartyName: counterpartyName,
    categoryName: categoryName,
    categoryCanonicalId: categoryCanonicalId,
    colorHex: colorHex,
    paidOn: paidOn,
    caption: caption,
    photoUrl: photoUrl,
    audience: audience,
    reactions: r,
    createdAt: createdAt,
    visibleUntil: _visibleUntil,
  );
}

/// Who reacted to my post (author only, BR-REA-02).
class Reactor {
  const Reactor({
    required this.user,
    required this.kind,
    required this.reactedAt,
  });

  final UserSummary user;
  final ReactionKind kind;
  final DateTime reactedAt;
}

/// My posts: live (others see them, under 24 hours) or archived (older).
enum MyPostsState {
  live,
  archived;

  String get wire => name;
}

/// The 24-hour life of a post (like a story).
abstract final class PostRules {
  static const visibleHours = 24;

  /// What is left of [visibleUntil] at [now]; zero once it has passed.
  static Duration timeLeft(DateTime now, DateTime visibleUntil) {
    final d = visibleUntil.difference(now);
    return d.isNegative ? Duration.zero : d;
  }
}

/// One page of the feed (TR-FED-01).
class FeedPage {
  const FeedPage(this.items, this.nextCursor);

  final List<Post> items;

  /// Null at the end.
  final String? nextCursor;
}

/// A pre-signed PUT for one photo (TR-MED-01).
class PhotoUploadTicket {
  const PhotoUploadTicket({
    required this.key,
    required this.url,
    required this.headers,
    required this.expiresAt,
  });

  /// Send as photoKey with the post.
  final String key;
  final String url;

  /// Send exactly these with the PUT: the signature covers them.
  final Map<String, String> headers;
  final DateTime expiresAt;
}

/// A photo ready to upload: shrunk and encoded (BR-PST-03).
class PreparedPhoto {
  const PreparedPhoto({
    required this.bytes,
    required this.contentType,
    required this.width,
    required this.height,
  });

  final List<int> bytes;

  /// image/jpeg or image/png.
  final String contentType;
  final int width;
  final int height;

  int get sizeBytes => bytes.length;
}
