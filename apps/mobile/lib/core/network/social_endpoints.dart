import 'api_paths.dart';

/// The operations of friends, groups, leaderboard, posts and feed (spec 13.4).
/// Listed in [ApiEndpoints.all], so the contract test checks each one.
abstract final class SocialEndpoints {
  // Friends (BR-FRD-01..04).
  static const searchUsers = ApiEndpoint('GET', '/v1/users/search');
  static const friendCode = ApiEndpoint('GET', '/v1/me/friend-code');
  static const createFriendRequest = ApiEndpoint('POST', '/v1/friend-requests');
  static const listFriendRequests = ApiEndpoint('GET', '/v1/friend-requests');
  static const acceptFriendRequest = ApiEndpoint(
    'POST',
    '/v1/friend-requests/{id}/accept',
  );
  static const declineFriendRequest = ApiEndpoint(
    'POST',
    '/v1/friend-requests/{id}/decline',
  );
  static const cancelFriendRequest = ApiEndpoint(
    'DELETE',
    '/v1/friend-requests/{id}',
  );
  static const listFriends = ApiEndpoint('GET', '/v1/friends');
  static const removeFriend = ApiEndpoint('DELETE', '/v1/friends/{userId}');
  static const listBlocks = ApiEndpoint('GET', '/v1/blocks');
  static const createBlock = ApiEndpoint('POST', '/v1/blocks');
  static const removeBlock = ApiEndpoint('DELETE', '/v1/blocks/{userId}');

  // Groups (BR-GRP-01..05).
  static const createGroup = ApiEndpoint('POST', '/v1/groups');
  static const listGroups = ApiEndpoint('GET', '/v1/groups');
  static const getGroup = ApiEndpoint('GET', '/v1/groups/{id}');
  static const renameGroup = ApiEndpoint('PATCH', '/v1/groups/{id}');
  static const newGroupCode = ApiEndpoint('POST', '/v1/groups/{id}/code');
  static const createJoinRequest = ApiEndpoint('POST', '/v1/join-requests');
  static const listJoinRequests = ApiEndpoint(
    'GET',
    '/v1/groups/{id}/join-requests',
  );
  static const approveJoinRequest = ApiEndpoint(
    'POST',
    '/v1/join-requests/{id}/approve',
  );
  static const declineJoinRequest = ApiEndpoint(
    'POST',
    '/v1/join-requests/{id}/decline',
  );
  static const removeMember = ApiEndpoint(
    'DELETE',
    '/v1/groups/{id}/members/{userId}',
  );
  static const notices = ApiEndpoint('GET', '/v1/me/notices');

  // Leaderboard (section 8).
  static const leaderboard = ApiEndpoint('GET', '/v1/groups/{id}/leaderboard');

  // Photos, posts, feed and reactions (BR-PST, BR-REA, TR-MED-01).
  static const postPhotoUpload = ApiEndpoint('POST', '/v1/media/post-photo');
  static const createPost = ApiEndpoint('POST', '/v1/posts');
  static const getPost = ApiEndpoint('GET', '/v1/posts/{id}');
  static const deletePost = ApiEndpoint('DELETE', '/v1/posts/{id}');
  static const feed = ApiEndpoint('GET', '/v1/feed');
  static const myPosts = ApiEndpoint('GET', '/v1/me/posts');
  static const putReaction = ApiEndpoint('PUT', '/v1/posts/{id}/reaction');
  static const deleteReaction = ApiEndpoint(
    'DELETE',
    '/v1/posts/{id}/reaction',
  );
  static const reactors = ApiEndpoint('GET', '/v1/posts/{id}/reactions');

  static const all = <ApiEndpoint>[
    searchUsers,
    friendCode,
    createFriendRequest,
    listFriendRequests,
    acceptFriendRequest,
    declineFriendRequest,
    cancelFriendRequest,
    listFriends,
    removeFriend,
    listBlocks,
    createBlock,
    removeBlock,
    createGroup,
    listGroups,
    getGroup,
    renameGroup,
    newGroupCode,
    createJoinRequest,
    listJoinRequests,
    approveJoinRequest,
    declineJoinRequest,
    removeMember,
    notices,
    leaderboard,
    postPhotoUpload,
    createPost,
    getPost,
    deletePost,
    feed,
    myPosts,
    putReaction,
    deleteReaction,
    reactors,
  ];
}
