import 'package:decimal/decimal.dart';

import '../../../../core/network/social_json.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/post.dart';

/// Wire models of the posts, feed, reactions and media routes (contract
/// schemas, checked by the contract test).
abstract final class PostsDto {
  static const postSchema = 'PostDto';
  static const postFields = [
    'id',
    'author',
    'isMine',
    'paymentId',
    'amount',
    'currency',
    'type',
    'counterpartyName',
    'categoryName',
    'categoryCanonicalId',
    'colorHex',
    'paidOn',
    'caption',
    'photoUrl',
    'audience',
    'reactions',
    'myReaction',
    'createdAt',
    'visibleUntil',
  ];
  static const createSchema = 'CreatePostDto';
  static const audienceSchema = 'PostAudienceDto';
  static const reactionStateSchema = 'ReactionStateDto';
  static const reactionStateFields = ['postId', 'reactions', 'myReaction'];
  static const reactionCountsSchema = 'ReactionCountsDto';
  static const putReactionSchema = 'PutReactionDto';
  static const reactorSchema = 'ReactorDto';
  static const reactorFields = ['user', 'kind', 'reactedAt'];
  static const uploadRequestSchema = 'CreatePostPhotoUploadDto';
  static const uploadSchema = 'PostPhotoUploadDto';
  static const uploadFields = ['key', 'url', 'method', 'headers', 'expiresAt'];

  static ReactionCounts counts(Object? json) {
    final m = json is Map ? json : const {};
    return ReactionCounts({
      for (final k in ReactionKind.values) k: (m[k.wire] as num?)?.toInt() ?? 0,
    });
  }

  static Post post(Map<String, Object?> j) {
    final audience = j['audience'];
    return Post(
      id: j['id']! as String,
      author: SocialJson.user(j['author']),
      isMine: (j['isMine'] as bool?) ?? false,
      paymentId: j['paymentId'] as String?,
      amount: Decimal.parse(j['amount']! as String),
      currency: (j['currency'] as String?) ?? 'MYR',
      type: j['type'] == 'received' ? PaymentType.received : PaymentType.spent,
      counterpartyName: (j['counterpartyName'] as String?) ?? '',
      categoryName: j['categoryName'] as String?,
      categoryCanonicalId: j['categoryCanonicalId'] as String?,
      colorHex: j['colorHex'] as String?,
      paidOn: (j['paidOn'] as String?) ?? '',
      caption: j['caption'] as String?,
      photoUrl: j['photoUrl'] as String?,
      audience: audience is Map
          ? PostAudience(
              friends: (audience['friends'] as bool?) ?? false,
              groupIds: [
                for (final g in (audience['groupIds'] as List?) ?? const [])
                  g as String,
              ],
            )
          : null,
      reactions: ReactionState(
        counts: counts(j['reactions']),
        mine: ReactionKind.fromWire(j['myReaction']),
      ),
      createdAt: SocialJson.time(j['createdAt']),
      visibleUntil: SocialJson.timeOrNull(j['visibleUntil']),
    );
  }

  static ReactionState reactionState(Map<String, Object?> j) => ReactionState(
    counts: counts(j['reactions']),
    mine: ReactionKind.fromWire(j['myReaction']),
  );

  static Reactor? reactor(Map<String, Object?> j) {
    final kind = ReactionKind.fromWire(j['kind']);
    if (kind == null) return null;
    return Reactor(
      user: SocialJson.user(j['user']),
      kind: kind,
      reactedAt: SocialJson.time(j['reactedAt']),
    );
  }

  static PhotoUploadTicket ticket(Map<String, Object?> j) => PhotoUploadTicket(
    key: j['key']! as String,
    url: j['url']! as String,
    headers: {
      for (final e in ((j['headers'] as Map?) ?? const {}).entries)
        '${e.key}': '${e.value}',
    },
    expiresAt: SocialJson.time(j['expiresAt']),
  );

  static Map<String, Object?> audience(PostAudience a) => {
    'friends': a.friends,
    'groupIds': a.groupIds,
  };

  static Map<String, Object?> create({
    required String id,
    required String paymentId,
    String? caption,
    String? photoKey,
    required PostAudience audience,
  }) => {
    'id': id,
    'paymentId': paymentId,
    'caption': ?caption,
    'photoKey': ?photoKey,
    'audience': PostsDto.audience(audience),
  };

  static Map<String, Object?> putReaction(ReactionKind k) => {'kind': k.wire};

  static Map<String, Object?> uploadRequest(String contentType, int size) => {
    'contentType': contentType,
    'sizeBytes': size,
  };
}
