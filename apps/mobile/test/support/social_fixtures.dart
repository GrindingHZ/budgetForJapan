import 'package:decimal/decimal.dart';
import 'package:bolui/features/friends/domain/entities/user_summary.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

/// JSON of the contract DTOs, for remote tests.
Map<String, Object?> userJson(String id, {String? name, String? avatarUrl}) => {
  'id': id,
  'username': id,
  'displayName': name ?? 'User $id',
  'avatarUrl': avatarUrl,
};

Map<String, Object?> postJson(
  String id, {
  String author = 'meiling',
  bool isMine = false,
  String amount = '12.50',
  String? photoUrl,
  Map<String, int>? reactions,
  String? myReaction,
  String? paymentId,
}) => {
  'id': id,
  'author': userJson(author, name: 'Mei Ling'),
  'isMine': isMine,
  'paymentId': paymentId,
  'amount': amount,
  'currency': 'MYR',
  'type': 'spent',
  'counterpartyName': 'ZUS COFFEE',
  'categoryName': 'Food & Dining',
  'categoryCanonicalId': 'food',
  'colorHex': '#E5483B',
  'paidOn': '2026-11-29',
  'caption': 'Flat white',
  'photoUrl': photoUrl,
  'audience': isMine
      ? {
          'friends': true,
          'groupIds': ['g1'],
        }
      : null,
  'reactions': {
    'like': 0,
    'wow': 0,
    'same': 0,
    'ouch': 0,
    'smart': 0,
    ...?reactions,
  },
  'myReaction': myReaction,
  'createdAt': '2026-11-29T09:57:20.000Z',
  'visibleUntil': '2026-11-30T09:57:20.000Z',
};

UserSummary user(String id, {String? name, String? avatarUrl}) => UserSummary(
  id: id,
  username: id,
  displayName: name ?? 'User $id',
  avatarUrl: avatarUrl,
);

Post post(
  String id, {
  UserSummary? author,
  bool isMine = false,
  String amount = '12.50',
  String? photoUrl,
  Map<ReactionKind, int> counts = const {},
  ReactionKind? mine,
  String? paymentId,
  String? caption = 'Flat white',
  PostAudience? audience,
  String counterpartyName = 'ZUS COFFEE',
  DateTime? createdAt,
}) => Post(
  id: id,
  author: author ?? user('meiling', name: 'Mei Ling'),
  isMine: isMine,
  paymentId: paymentId,
  amount: Decimal.parse(amount),
  currency: 'MYR',
  type: PaymentType.spent,
  counterpartyName: counterpartyName,
  categoryName: 'Food & Dining',
  categoryCanonicalId: 'food',
  colorHex: '#E5483B',
  paidOn: '2026-11-29',
  caption: caption,
  photoUrl: photoUrl,
  audience: audience,
  reactions: ReactionState(counts: ReactionCounts(counts), mine: mine),
  createdAt: createdAt ?? DateTime.utc(2026, 11, 29, 9, 57),
);
