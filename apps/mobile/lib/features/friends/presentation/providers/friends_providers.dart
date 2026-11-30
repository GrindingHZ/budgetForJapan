import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/social.dart';
import '../../domain/entities/friends.dart';
import '../../domain/entities/user_summary.dart';
import '../../domain/repositories/friends_repository.dart';

/// Friends, by display name.
final friendsListProvider = FutureProvider.autoDispose<List<Friend>>(
  (ref) => ref.watch(friendsRepositoryProvider).friends(),
);

/// Pending requests in or out, newest first (BR-FRD-02).
final friendRequestsProvider = FutureProvider.autoDispose
    .family<List<FriendRequest>, RequestDirection>(
      (ref, d) => ref.watch(friendsRepositoryProvider).requests(d),
    );

final blocksProvider = FutureProvider.autoDispose<List<BlockedUser>>(
  (ref) => ref.watch(friendsRepositoryProvider).blocks(),
);

final myFriendCodeProvider = FutureProvider.autoDispose<FriendCode>(
  (ref) => ref.watch(friendsRepositoryProvider).myFriendCode(),
);

/// The friend actions; each refreshes the lists after it worked.
class FriendsActions {
  FriendsActions(this._ref);

  final Ref _ref;

  FriendsRepository get _repo => _ref.read(friendsRepositoryProvider);

  void refresh() {
    _ref.invalidate(friendsListProvider);
    _ref.invalidate(friendRequestsProvider);
    _ref.invalidate(blocksProvider);
  }

  Future<T> _then<T>(Future<T> f) async {
    final v = await f;
    refresh();
    return v;
  }

  Future<UserSummary?> find(String username) => _repo.findByUsername(username);

  Future<FriendRequest> sendToUsername(String username) =>
      _then(_repo.sendToUsername(username));

  Future<FriendRequest> sendToCode(String code) =>
      _then(_repo.sendToCode(code));

  Future<FriendRequest> accept(String id) => _then(_repo.accept(id));

  Future<FriendRequest> decline(String id) => _then(_repo.decline(id));

  Future<void> cancel(String id) => _then(_repo.cancel(id));

  Future<void> remove(String userId) => _then(_repo.removeFriend(userId));

  Future<void> block(String userId) => _then(_repo.block(userId));

  Future<void> unblock(String userId) => _then(_repo.unblock(userId));
}

final friendsActionsProvider = Provider<FriendsActions>(FriendsActions.new);
