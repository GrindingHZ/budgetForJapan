import 'user_summary.dart';

/// A friendship (BR-FRD-01..03).
class Friend {
  const Friend({required this.user, required this.since});

  final UserSummary user;
  final DateTime since;
}

enum RequestDirection {
  incoming('in'),
  outgoing('out');

  const RequestDirection(this.wire);
  final String wire;

  static RequestDirection fromWire(String v) =>
      v == 'in' ? RequestDirection.incoming : RequestDirection.outgoing;
}

enum FriendRequestStatus {
  pending,
  accepted,
  declined,
  cancelled,
  expired;

  static FriendRequestStatus fromWire(String v) =>
      values.firstWhere((e) => e.name == v, orElse: () => pending);
}

/// A friend request (BR-FRD-02). [user] is the other person.
class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.direction,
    required this.user,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final RequestDirection direction;
  final UserSummary user;
  final FriendRequestStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;

  /// Both asked: the request became a friendship at once (BR-FRD-02).
  bool get isFriendship => status == FriendRequestStatus.accepted;
}

/// A user the caller blocked (BR-FRD-04).
class BlockedUser {
  const BlockedUser({required this.user, required this.blockedAt});

  final UserSummary user;
  final DateTime blockedAt;
}

/// The caller's friend code and the QR link (BR-FRD-01).
class FriendCode {
  const FriendCode({required this.code, required this.link});

  final String code;

  /// `bolui://friend/<code>`.
  final String link;
}
