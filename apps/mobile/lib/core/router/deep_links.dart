import 'routes.dart';

/// Deep links (spec 12.1, TR-PSH-10): `bolui://` links from QR codes, shared
/// links and notification taps, mapped to app routes.
///
/// - `bolui://friend/<code>` → `/friends/add?code=<code>` (the friend QR)
/// - `bolui://post/<id>` → `/posts/<id>`
/// - `bolui://group/<id>` → `/groups/<id>`
///
/// The Android intent filter (AndroidManifest.xml, MainActivity) accepts the
/// scheme `bolui` with these hosts; Flutter hands the full URI to go_router,
/// whose top-level redirect calls [deepLinkLocation].
abstract final class DeepLinks {
  static const scheme = 'bolui';

  static const friendHost = 'friend';
  static const postHost = 'post';
  static const groupHost = 'group';

  /// Social → Friends (notification `friend_request_accepted`).
  static final friends = Routes.socialTab('friends');

  /// Social → Friends with the requests open (notification `friend_request_received`).
  static final friendRequests = Routes.socialTab('requests');
  static String friendAdd(String code) => Routes.friendsAddCode(code);
  static String post(String id) => Routes.post(Uri.encodeComponent(id));
  static String group(String id) => Routes.group(Uri.encodeComponent(id));

  /// `bolui://friend/<code>` for a code (what the friend QR shows).
  static String friendLink(String code) =>
      '$scheme://$friendHost/${Uri.encodeComponent(code)}';
}

/// The app location for a `bolui://` link, or null when [uri] is not one
/// (then the router handles it as a normal location). An unknown host or a
/// link without an id goes to Home.
String? deepLinkLocation(Uri uri) {
  if (uri.scheme.toLowerCase() != DeepLinks.scheme) return null;
  final host = uri.host.toLowerCase();
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  // Spec 12.1 also names the query form `…://add-friend?code=…`.
  final id = (segments.isEmpty ? uri.queryParameters['code'] : segments.first)
      ?.trim();
  if (id == null || id.isEmpty) return Routes.home;
  return switch (host) {
    DeepLinks.friendHost || 'add-friend' => DeepLinks.friendAdd(id),
    DeepLinks.postHost => DeepLinks.post(id),
    DeepLinks.groupHost => DeepLinks.group(id),
    _ => Routes.home,
  };
}
