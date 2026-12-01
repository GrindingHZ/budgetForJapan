import '../../../../core/router/deep_links.dart';
import '../../../../core/router/routes.dart';

/// What a push does when tapped (TR-PSH-10): the data payload `{type, id}`
/// of spec 7.5 / packages/api-contract README "Push".
sealed class PushAction {
  const PushAction();
}

/// Open [location] in the router.
final class OpenLocation extends PushAction {
  const OpenLocation(this.location);

  final String location;

  @override
  bool operator ==(Object other) =>
      other is OpenLocation && other.location == location;

  @override
  int get hashCode => location.hashCode;

  @override
  String toString() => 'OpenLocation($location)';
}

/// `{type: "sync"}`: pull now (TR-SYN-04).
final class TriggerSync extends PushAction {
  const TriggerSync();

  @override
  bool operator ==(Object other) => other is TriggerSync;

  @override
  int get hashCode => 1;
}

/// An unknown type or a payload without the id it needs.
final class IgnorePush extends PushAction {
  const IgnorePush();

  @override
  bool operator ==(Object other) => other is IgnorePush;

  @override
  int get hashCode => 2;
}

/// The push types of the contract.
abstract final class PushTypes {
  static const friendRequestReceived = 'friend_request_received';
  static const friendRequestAccepted = 'friend_request_accepted';
  static const joinRequest = 'join_request';
  static const joinApproved = 'join_approved';
  static const newPost = 'new_post';
  static const reaction = 'reaction';
  static const insightReady = 'insight_ready';
  static const sync = 'sync';
}

final _month = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

/// The action for a tapped push with [type] and [id].
PushAction pushActionFor(String? type, String? id) {
  final v = id?.trim() ?? '';
  final hasId = v.isNotEmpty;
  return switch (type) {
    PushTypes.friendRequestReceived ||
    'friend_request' => OpenLocation(DeepLinks.friendRequests),
    PushTypes.friendRequestAccepted => OpenLocation(DeepLinks.friends),
    PushTypes.joinRequest ||
    PushTypes.joinApproved when hasId => OpenLocation(DeepLinks.group(v)),
    PushTypes.newPost ||
    PushTypes.reaction when hasId => OpenLocation(DeepLinks.post(v)),
    PushTypes.insightReady => OpenLocation(
      _month.hasMatch(v) ? Routes.insightMonth(v) : Routes.insights,
    ),
    PushTypes.sync => const TriggerSync(),
    _ => const IgnorePush(),
  };
}

/// The action for a data payload map.
PushAction pushActionForData(Map<String, Object?> data) =>
    pushActionFor(data['type']?.toString(), data['id']?.toString());
