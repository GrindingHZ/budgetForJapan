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
  static const plan = '/plan';
  static const social = '/social';
  static const me = '/me';

  // Full screen over the shell.
  static const checkPayments = '/check';
  static const addPayment = '/payments/add';
  static String payment(String id) => '/payments/$id';
  static String share(String paymentId) => '/share/$paymentId';
  static const insights = '/me/insights';

  // Settings.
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
