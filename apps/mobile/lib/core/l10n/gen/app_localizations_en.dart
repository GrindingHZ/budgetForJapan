// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Saku';

  @override
  String get tagline => 'Every ringgit, one swipe.';

  @override
  String get navHome => 'Home';

  @override
  String get navActivity => 'Activity';

  @override
  String get navPlan => 'Plan';

  @override
  String get navSocial => 'Social';

  @override
  String get navMe => 'Me';

  @override
  String envBanner(String env, String host) {
    return '$env · $host';
  }

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get placeholderBody => 'This part of Saku is still being built.';

  @override
  String get loadFailed =>
      'Saku could not load your data. Close Saku and open it again.';

  @override
  String get trackingOn => 'Tracking payments';

  @override
  String get trackingOff => 'Tracking stopped';

  @override
  String get trackingFix => 'Fix';

  @override
  String get trackingNoAccess =>
      'Turn on notification access so Saku can read payments.';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments to check',
      one: '1 payment to check',
    );
    return '$_temp0';
  }

  @override
  String get latestPayments => 'Latest payments';

  @override
  String get noPaymentsYet =>
      'No payments yet. They show up here after you check them.';

  @override
  String get addPayment => 'Add payment';

  @override
  String get seeAll => 'See all';

  @override
  String get ownTransfer => 'Own transfer';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get unknownShop => 'Unknown shop';

  @override
  String get checkPaymentsTitle => 'Check payments';

  @override
  String checkCounter(int index, int total) {
    return '$index of $total';
  }

  @override
  String get spent => 'Spent';

  @override
  String get received => 'Received';

  @override
  String get notAPayment => 'Not a payment';

  @override
  String get savePayment => 'Save payment';

  @override
  String get saveAll => 'Save all';

  @override
  String get undo => 'Undo';

  @override
  String paymentSavedSnack(String what) {
    return 'Payment saved: $what';
  }

  @override
  String notAPaymentSnack(String what) {
    return 'Not a payment: $what';
  }

  @override
  String allSavedSnack(int count) {
    return '$count payments saved';
  }

  @override
  String get alreadySaved => 'Already saved, so it was not added again.';

  @override
  String get directionUnclear => 'Spent or received? Pick one to save.';

  @override
  String get allCaughtUp => 'All caught up';

  @override
  String get allCaughtUpBody => 'No payments to check.';

  @override
  String get backHome => 'Back to Home';

  @override
  String get youUsuallyPick => 'You usually pick';

  @override
  String get mostPeoplePick => 'Most people pick';

  @override
  String get youPicked => 'You picked';

  @override
  String get suggested => 'Suggested';

  @override
  String get more => 'More…';

  @override
  String get myOwnMoney => 'My own money';

  @override
  String get ownTransferHint => 'Left out of income and spending';

  @override
  String addToMyAccountsTitle(String name) {
    return 'Add $name to My accounts?';
  }

  @override
  String get addToMyAccountsBody =>
      'Payments to or from this name will count as own transfers.';

  @override
  String get addedToMyAccounts => 'Added to My accounts';

  @override
  String fromApp(String app) {
    return 'From $app';
  }

  @override
  String get add => 'Add';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get done => 'Done';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get close => 'Close';

  @override
  String get fieldAmount => 'Amount';

  @override
  String get fieldShop => 'Shop';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldDateTime => 'Date and time';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldType => 'Type';

  @override
  String get fieldSource => 'Source';

  @override
  String get shopHint => 'Shop or person';

  @override
  String get noteHint => 'Add a note';

  @override
  String get invalidAmount => 'Enter an amount above zero';

  @override
  String get categorySheetTitle => 'Pick a category';

  @override
  String get mostUsed => 'Most used';

  @override
  String get allCategoriesLabel => 'All categories';

  @override
  String get noCategory => 'No category';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityMonth => 'Month';

  @override
  String get activityAll => 'All';

  @override
  String get searchHint => 'Search shop or note';

  @override
  String get filterCategory => 'Category';

  @override
  String get noResults => 'No payments match.';

  @override
  String spentTotal(String amount) {
    return 'Spent $amount';
  }

  @override
  String receivedTotal(String amount) {
    return 'Received $amount';
  }

  @override
  String get paymentTitle => 'Payment';

  @override
  String get sourceManual => 'Added by hand';

  @override
  String sourceNotification(String app) {
    return 'From $app notification';
  }

  @override
  String get rawNotification => 'Notification text';

  @override
  String get hideFromLeaderboards => 'Hide from leaderboards';

  @override
  String get hideFromLeaderboardsHint => 'Still counts in your own totals';

  @override
  String get ownTransferSwitchHint =>
      'Left out of income, spending and leaderboards';

  @override
  String get share => 'Share';

  @override
  String get deletePaymentTitle => 'Delete this payment?';

  @override
  String get deletePaymentBody => 'It is removed from your totals.';

  @override
  String get paymentDeleted => 'Payment deleted';

  @override
  String get paymentNotFound => 'This payment is gone.';

  @override
  String changeAllTitle(int count, String name) {
    return 'Also change the past $count payments to $name?';
  }

  @override
  String get changeAll => 'Change all';

  @override
  String get onlyThisOne => 'Only this one';

  @override
  String pastChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more payments changed',
      one: '1 more payment changed',
    );
    return '$_temp0';
  }

  @override
  String get categoryChanged => 'Category changed';

  @override
  String get addPaymentTitle => 'Add payment';

  @override
  String get paymentAdded => 'Payment added';

  @override
  String get notificationLogTitle => 'Notification log';

  @override
  String get logEmpty =>
      'No notifications yet. Notifications from your payment apps show here.';

  @override
  String get logFilterAll => 'All';

  @override
  String get logFilterWaiting => 'Waiting';

  @override
  String get logFilterNotPayment => 'Not a payment';

  @override
  String get logFilterNoText => 'No text';

  @override
  String get dispWaiting => 'Waiting in Check payments';

  @override
  String get dispPending => 'Processing';

  @override
  String get dispAllowlist => 'App not ticked';

  @override
  String get dispNoRule => 'No amount found';

  @override
  String get dispDuplicate => 'Duplicate';

  @override
  String get dispSummary => 'Group summary';

  @override
  String get dispEmpty => 'No text';

  @override
  String get dispError => 'Error';

  @override
  String get dispInfo => 'Info';

  @override
  String get itIsAPayment => 'It\'s a payment';

  @override
  String get madeCard => 'Added to Check payments';

  @override
  String get noAmountInText => 'This text has no RM amount.';

  @override
  String get clearLog => 'Clear log';

  @override
  String get refresh => 'Refresh';

  @override
  String get paymentAppsTitle => 'Payment apps';

  @override
  String get paymentAppsBody =>
      'Saku reads notifications only from the apps you tick.';

  @override
  String get paymentAppsSearch => 'Search apps';

  @override
  String get paymentAppsEmpty => 'No apps found.';

  @override
  String get paymentAppsNone => 'No apps ticked: Saku reads nothing.';

  @override
  String get paymentAppsSaved => 'Payment apps saved';

  @override
  String get troubleshootingTitle => 'Troubleshooting';

  @override
  String get restartTracking => 'Restart payment tracking';

  @override
  String get restartTrackingBody =>
      'Use this when new payments stop showing up in Saku.';

  @override
  String get reconnectAttempted =>
      'Trying to reconnect. If an alert appears, tap it.';

  @override
  String get reconnectNoAccess =>
      'Notification access is off. Turn it on first.';

  @override
  String get reconnectThrottled =>
      'Saku tried a moment ago. Wait a little and try again.';

  @override
  String get reconnectFailed => 'Saku could not restart tracking.';

  @override
  String get forceStopTitle => 'Don\'t Force stop Saku';

  @override
  String get forceStopBody =>
      'If you Force stop Saku in Android settings, Android stops payment tracking until you open Saku again. This is an Android rule.';

  @override
  String get batteryTitle => 'Battery: No restrictions';

  @override
  String get batteryBody =>
      'Set Saku\'s battery use to No restrictions, so Android does not stop tracking in the background.';

  @override
  String get batteryDone => 'Battery use is not restricted.';

  @override
  String get openBatterySettings => 'Open battery settings';

  @override
  String get xiaomiTitle => 'Xiaomi, Redmi, POCO: Autostart';

  @override
  String get xiaomiBody =>
      'Turn on Autostart for Saku, set Battery saver to No restrictions, and lock Saku in Recent apps.';

  @override
  String get openAutostart => 'Open Autostart settings';

  @override
  String get testNotification => 'Test a notification';

  @override
  String get testNotificationBody =>
      'Paste a sample notification to check the amount and shop.';

  @override
  String get notificationText => 'Notification text';

  @override
  String get testButton => 'Test';

  @override
  String get parserNoMatch => 'No RM amount found: this text would be skipped.';

  @override
  String get parserKnown => 'Exact rule';

  @override
  String get parserGeneric => 'Generic rule';

  @override
  String get notificationAccess => 'Notification access';

  @override
  String get accessOn => 'On';

  @override
  String get accessOff => 'Off';

  @override
  String get listenerConnected => 'Listener connected';

  @override
  String get listenerDisconnected => 'Listener not connected';

  @override
  String get openAccessSettings => 'Open notification access';

  @override
  String get onbWelcomeTitle => 'Every ringgit, one swipe.';

  @override
  String get onbWelcomeBody =>
      'Saku reads your bank and wallet notifications, so you do not type payments. You check each one with one swipe.';

  @override
  String get getStarted => 'Get started';

  @override
  String onbStep(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get onbAccessTitle => 'Turn on notification access';

  @override
  String get onbAccessBody =>
      'Saku reads notifications only from the payment apps you pick. Nothing counts until you check it.';

  @override
  String get turnOnAccess => 'Turn on access';

  @override
  String get onbBlockedTitle => 'Android blocked access';

  @override
  String get onbBlockedBody =>
      'Android 13 and later block this for apps installed from an APK. Open App info, tap ⋮, then Allow restricted settings. Then turn on access again.';

  @override
  String get openAppInfo => 'Open App info';

  @override
  String get onbAppsTitle => 'Pick your payment apps';

  @override
  String get onbRunningTitle => 'Keep tracking running';

  @override
  String get onbRunningBody =>
      'Android may stop apps in the background. These steps keep payment tracking alive.';

  @override
  String get onbReadyTitle => 'You\'re set';

  @override
  String get onbReadyBody =>
      'New payments wait in Check payments. Swipe right to save, left for Not a payment.';

  @override
  String get finishOnboarding => 'Start using Saku';

  @override
  String get meTitle => 'Me';

  @override
  String get insights => 'Insights';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsMyAccounts => 'My accounts';

  @override
  String get settingsCategories => 'Categories and buckets';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsSync => 'Sync status';

  @override
  String get settingsUpdates => 'Check for updates';

  @override
  String get settingsPrivacy => 'Privacy notice';

  @override
  String get settingsAbout => 'About';

  @override
  String aboutBody(String host, String version) {
    return 'API $host · version $version';
  }

  @override
  String get socialFeed => 'Feed';

  @override
  String get socialFriends => 'Friends';

  @override
  String get socialGroups => 'Groups';

  @override
  String get planTitle => 'Plan';

  @override
  String get sharePaymentTitle => 'Share payment';

  @override
  String get numberPadBackspace => 'Delete digit';
}
