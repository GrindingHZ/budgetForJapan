/// Route paths. Other features add their screens by path (TR-ARC-04: a feature
/// opens another feature's screen only through the router).
abstract final class Routes {
  static const onboarding = '/onboarding';

  // The 5 shell destinations (ui-direction.md).
  static const home = '/home';
  static const activity = '/activity';

  /// Activity with only the uncategorized payments of [year]-[month] (Plan →
  /// Categorise). [nonce] makes each tap a new link.
  static String activityUncategorized(int year, int month, int nonce) =>
      '$activity?filter=uncategorized'
      '&month=$year-${month.toString().padLeft(2, '0')}&t=$nonce';

  /// Activity with only [categoryId]'s payments of [year]-[month] (Plan →
  /// a category). [nonce] makes each tap a new link.
  static String activityCategory(
    String categoryId,
    int year,
    int month,
    int nonce,
  ) =>
      '$activity?filter=category'
      '&category=${Uri.encodeQueryComponent(categoryId)}'
      '&month=$year-${month.toString().padLeft(2, '0')}&t=$nonce';
  static const plan = '/plan';
  static const social = '/social';
  static const me = '/me';

  // Full screen over the shell.
  static const checkPayments = '/check';
  static const addPayment = '/payments/add';
  static String payment(String id) => '/payments/$id';
  static String share(String paymentId) => '/share/$paymentId';

  // Social (P5/P6). Deep links: bolui://friend/<code> → /friends/add?code=,
  // bolui://post/<id> → /posts/<id>, bolui://group/<id> → /groups/<id>.
  static const friends = '/friends';

  /// The Social tab with [tab] open: feed | friends | requests | groups.
  static String socialTab(String tab) => '$social?tab=$tab';
  static const friendsAdd = '/friends/add';
  static String friendsAddCode(String code) =>
      '$friendsAdd?code=${Uri.encodeQueryComponent(code)}';
  static const friendsQr = '/friends/qr';
  static const friendsBlocks = '/friends/blocks';
  static String post(String id) => '/posts/$id';

  /// My posts after their 24 hours (Me → Social → Archive).
  static const archive = '/me/archive';
  static String group(String id) => '/groups/$id';
  static const insights = '/me/insights';

  /// One month of Insights, [month] = `YYYY-MM` (notification `insight_ready`).
  static String insightMonth(String month) => '$insights/$month';

  // Settings.
  static const settings = '/settings';
  static const developerOptions = '/settings/developer';
  static const designSystem = '/settings/developer/design';
  static const paymentApps = '/settings/payment-apps';
  static const notificationLog = '/settings/notification-log';
  static const troubleshooting = '/settings/troubleshooting';
  static const about = '/settings/about';
  static const account = '/settings/account';
  static const myAccounts = '/settings/my-accounts';
  static const categories = '/settings/categories';
  static const notifications = '/settings/notifications';
  static const sync = '/settings/sync';
  static const updates = '/settings/updates';
  static const privacy = '/settings/privacy';

  // Accounts and sync (P3).
  static const signIn = '/sign-in';
  static const syncIssues = '/settings/sync/issues';
}
