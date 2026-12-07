// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BoLui';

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
  String get placeholderBody => 'This part of BoLui is still being built.';

  @override
  String get loadFailed =>
      'BoLui could not load your data. Close BoLui and open it again.';

  @override
  String get trackingOn => 'Tracking payments';

  @override
  String get trackingOff => 'Tracking stopped';

  @override
  String get trackingFix => 'Fix';

  @override
  String get trackingNoAccess =>
      'Turn on notification access so BoLui can read payments.';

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
  String get uncategorized => 'Uncategorised';

  @override
  String get unknownShop => 'Unknown shop';

  @override
  String get homeSpentThisMonth => 'Spent this month';

  @override
  String homeSpentBy(String date) {
    return 'Spent by $date';
  }

  @override
  String get homeHideChart => 'Hide chart';

  @override
  String get homeShowChart => 'Show chart';

  @override
  String get homeWaitingBody => 'Swipe to save or skip each one';

  @override
  String get homeCheck => 'Check';

  @override
  String get homeEmptyTitle => 'Your spending shows up here';

  @override
  String homeInsightTitle(String month) {
    return 'Your $month summary is ready';
  }

  @override
  String get homeInsightBody => 'See where your money went and what changed.';

  @override
  String get homeInsightAction => 'Read summary';

  @override
  String get checkPaymentsTitle => 'Check payments';

  @override
  String checkLeft(int count) {
    return '$count left';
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
  String get allCaughtUp => 'You\'re all caught up';

  @override
  String get allCaughtUpBody =>
      'New payments show up here as soon as BoLui reads them.';

  @override
  String get checkSwipeHint =>
      'Swipe right to save, left if it is not a payment';

  @override
  String get youUsuallyPick => 'You usually pick';

  @override
  String get mostPeoplePick => 'Most people pick this';

  @override
  String get youPicked => 'You picked';

  @override
  String get suggested => 'Suggested';

  @override
  String get aiSuggests => 'Suggested by AI';

  @override
  String aiReadAmount(String amount) {
    return 'AI read $amount';
  }

  @override
  String get aiMightNotBePayment => 'Might not be a payment';

  @override
  String get unchecked => 'Unchecked';

  @override
  String get more => 'More…';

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
  String get fieldFrom => 'From';

  @override
  String get fieldPaidTo => 'Paid to';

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
  String get activityToday => 'Today';

  @override
  String get activityYesterday => 'Yesterday';

  @override
  String get activityPreviousMonth => 'Previous month';

  @override
  String get activityNextMonth => 'Next month';

  @override
  String get activityClearSearch => 'Clear search';

  @override
  String get activityEmptyTitle => 'No payments yet';

  @override
  String get activityLoadFailedTitle => 'Something went wrong';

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
  String get paymentOptionsHeader => 'Options';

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
  String addPaymentToday(String time) {
    return 'Today, $time';
  }

  @override
  String get addPaymentByHand => 'Added by hand';

  @override
  String get addPaymentDiscardTitle => 'Discard this payment?';

  @override
  String get addPaymentDiscardBody =>
      'The amount and details you typed are not saved.';

  @override
  String get addPaymentDiscard => 'Discard';

  @override
  String get addPaymentKeepEditing => 'Keep editing';

  @override
  String get notificationLogTitle => 'Notification log';

  @override
  String get logEmpty =>
      'No notifications yet. Notifications from your payment apps show here.';

  @override
  String get logEmptyTitle => 'Nothing logged yet';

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
  String get dispAllowlist => 'App not turned on';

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
  String get dispNotPayment => 'Not a payment';

  @override
  String get dispInfo => 'Info';

  @override
  String get dispSaved => 'Saved as a payment';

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
      'BoLui reads notifications only from the apps you turn on.';

  @override
  String get paymentAppsSearch => 'Search apps';

  @override
  String get paymentAppsEmpty => 'No apps found.';

  @override
  String get paymentAppsNone => 'No apps turned on: BoLui reads nothing.';

  @override
  String get paymentAppsSaved => 'Payment apps saved';

  @override
  String get troubleshootingTitle => 'Troubleshooting';

  @override
  String get tsTrackingSection => 'Payment tracking';

  @override
  String get tsOpen => 'Open';

  @override
  String get restartTracking => 'Restart payment tracking';

  @override
  String get restartTrackingBody =>
      'Use this when new payments stop showing up in BoLui.';

  @override
  String get reconnectAttempted =>
      'Trying to reconnect. If an alert appears, tap it.';

  @override
  String get reconnectNoAccess =>
      'Notification access is off. Turn it on first.';

  @override
  String get reconnectThrottled =>
      'BoLui tried a moment ago. Wait a little and try again.';

  @override
  String get reconnectFailed => 'BoLui could not restart tracking.';

  @override
  String get forceStopTitle => 'Don\'t Force stop BoLui';

  @override
  String get forceStopBody =>
      'If you Force stop BoLui in Android settings, Android stops payment tracking until you open BoLui again. This is an Android rule.';

  @override
  String get batteryTitle => 'Battery: No restrictions';

  @override
  String get batteryBody =>
      'Set BoLui\'s battery use to No restrictions, so Android does not stop tracking in the background.';

  @override
  String get batteryDone => 'Battery use is not restricted.';

  @override
  String get openBatterySettings => 'Open battery settings';

  @override
  String get xiaomiTitle => 'Xiaomi, Redmi, POCO: Autostart';

  @override
  String get xiaomiBody =>
      'Turn on Autostart for BoLui, set Battery saver to No restrictions, and lock BoLui in Recent apps.';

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
      'BoLui reads your bank and wallet notifications, so you do not type payments. You check each one with one swipe.';

  @override
  String get getStarted => 'Get started';

  @override
  String get onbSetupTitle => 'Set up BoLui';

  @override
  String onbStep(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get onbAccessTitle => 'Turn on notification access';

  @override
  String get onbAccessBody =>
      'BoLui reads notifications only from the payment apps you pick. Nothing counts until you check it.';

  @override
  String get turnOnAccess => 'Turn on access';

  @override
  String get onbBlockedTitle => 'Android locks this at first';

  @override
  String get onbBlockedBody =>
      'You installed BoLui from a file, not from the Play Store, so Android keeps notification access locked until you unlock it yourself. Do these three steps in order. It takes about a minute.';

  @override
  String onbPhone(String brand, String release) {
    return 'Your phone: $brand, Android $release';
  }

  @override
  String onbPhoneBrand(String brand) {
    return 'Your phone: $brand';
  }

  @override
  String get onbGuideTryTitle => 'Let Android refuse once';

  @override
  String get onbGuideTryBody =>
      'Tap BoLui in the list, then tap the switch. Android refuses and shows \"App was denied access\" or \"Restricted setting\". That is expected: the next step only appears after it. Close the message and come back here.';

  @override
  String get onbGuideTryAction => '1. Open notification access';

  @override
  String get onbGuideAllowTitle => 'Allow restricted settings';

  @override
  String get onbGuideAllowBody =>
      'On the App info page, tap ⋮ at the top right, then \"Allow restricted settings\". Confirm with your PIN or fingerprint, then come back here. No ⋮ at the top? Do step 1 again first.';

  @override
  String get onbGuideAllowBodyXiaomi =>
      'On the App info page, find \"Allow restricted settings\". Tap ⋮ at the top right; on some Xiaomi versions it is a row further down the page instead. Confirm with your PIN or fingerprint, then come back here. Not there? Do step 1 again first.';

  @override
  String get onbGuideAllowAction => '2. Open App info';

  @override
  String get onbGuideTurnOnTitle => 'Turn on notification access';

  @override
  String get onbGuideTurnOnBody =>
      'Tap BoLui again. The switch works now: turn it on, then tap Allow.';

  @override
  String get onbGuideTurnOnBodyXiaomi =>
      'Tap BoLui again. The switch works now: turn it on, then tap Allow. If your phone shows a warning with a countdown first, wait for it to finish and tap OK.';

  @override
  String get onbGuideTurnOnAction => '3. Open notification access';

  @override
  String get onbGuideMissed =>
      'Still locked? Tap step 2 and do it again. If there is no ⋮ menu there, do step 1 first.';

  @override
  String get openAppInfo => 'Open App info';

  @override
  String get onbAppsTitle => 'Pick your payment apps';

  @override
  String get onbPickApps => 'Pick payment apps';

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
  String get finishOnboarding => 'Start using BoLui';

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
  String get settingsPaymentsSection => 'Payments';

  @override
  String get settingsAccountSection => 'Account and privacy';

  @override
  String get settingsAboutApp => 'About BoLui';

  @override
  String get settingsLicences => 'Licences';

  @override
  String get settingsOpen => 'Open settings';

  @override
  String get meSignedOut => 'Not signed in';

  @override
  String get meSignedOutBody => 'Your payments stay on this phone.';

  @override
  String get meInsightsBody => 'Your monthly summaries';

  @override
  String get meSettingsBody => 'Payments, account and notifications';

  @override
  String get meYourMoney => 'Your money';

  @override
  String get meFriendsBody => 'People who see the payments you share';

  @override
  String get meGroupsBody => 'Group leaderboards and posts';

  @override
  String get meAppSection => 'App';

  @override
  String get meStatPayments => 'Payments this month';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutServer => 'Server';

  @override
  String get developerOptionsTitle => 'Developer options';

  @override
  String get developerOptionsOn => 'Developer options on';

  @override
  String get developerOptionsAlreadyOn => 'Developer options are already on';

  @override
  String get developerOptionsUse => 'Use developer options';

  @override
  String get developerDesignSystem => 'Design system';

  @override
  String get developerToolsSection => 'Tools';

  @override
  String get designSystemDarkMode => 'Dark mode';

  @override
  String get uiBack => 'Back';

  @override
  String get uiDismiss => 'Dismiss';

  @override
  String get uiResendCode => 'Resend code';

  @override
  String uiResendCodeIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String uiApproxMinutes(int minutes) {
    return 'Approx. $minutes min';
  }

  @override
  String get uiStepDone => 'Done';

  @override
  String get uiStepCurrent => 'Current step';

  @override
  String get uiStepTodo => 'Not started';

  @override
  String get insightsEmpty =>
      'No monthly summaries yet. BoLui writes one on the 1st of each month for the month before.';

  @override
  String get insightsSignedOut =>
      'Sign in to get a monthly summary of your payments.';

  @override
  String get insightsSummaryByAi =>
      'Summary written by AI from the facts below.';

  @override
  String get insightsSummaryByTemplate => 'Summary built from the facts below.';

  @override
  String get insightsChangedNotice => 'Written before later changes';

  @override
  String get insightsChangedBody =>
      'You changed payments of this month after the summary was written. The facts below are up to date.';

  @override
  String get insightsFacts => 'Facts';

  @override
  String get insightsNoFacts => 'No facts for this month.';

  @override
  String get insightsNotFound => 'There is no summary for this month.';

  @override
  String get insightsLoadFailed =>
      'Couldn\'t load your summaries. Pull down to try again.';

  @override
  String get insightsLoadMore => 'Show older months';

  @override
  String get insightsSignedOutTitle => 'Monthly summaries';

  @override
  String get insightsEmptyTitle => 'No summaries yet';

  @override
  String get insightsErrorTitle => 'Something went wrong';

  @override
  String get insightsRecurringTitle => 'Recurring bills';

  @override
  String get insightsGroupsTitle => 'Your groups';

  @override
  String get notifIntro =>
      'Choose which notifications BoLui shows on this phone. They arrive when BoLui syncs: right away while it is open, otherwise within about 15 minutes.';

  @override
  String get notifFriendRequestReceived => 'Friend requests';

  @override
  String get notifFriendRequestReceivedHint => 'Someone wants to be friends';

  @override
  String get notifFriendRequestAccepted => 'Accepted friend requests';

  @override
  String get notifFriendRequestAcceptedHint =>
      'Someone accepted your friend request';

  @override
  String get notifJoinRequest => 'Join requests';

  @override
  String get notifJoinRequestHint => 'Someone asked to join a group you own';

  @override
  String get notifJoinApproved => 'Join approvals';

  @override
  String get notifJoinApprovedHint => 'You joined a group';

  @override
  String get notifNewPost => 'New posts';

  @override
  String get notifNewPostHint => 'A friend or group member shared a payment';

  @override
  String get notifReaction => 'Reactions';

  @override
  String get notifReactionHint =>
      'People reacted to your post (at most one every 10 minutes per post)';

  @override
  String get notifInsightReady => 'Monthly summary';

  @override
  String get notifInsightReadyHint => 'Your summary of last month is ready';

  @override
  String get notifSaveFailed => 'Couldn\'t save the change. Try again.';

  @override
  String get notifLoadFailed => 'Couldn\'t load your notification settings.';

  @override
  String get notifSignedOut => 'Sign in to choose notifications.';

  @override
  String get notifTrackingNote =>
      '\"Payment tracking stopped\" alerts come from this phone and are always on.';

  @override
  String get notifChannelSocial => 'Friends and groups';

  @override
  String get notifTitleFriendRequestReceived => 'New friend request';

  @override
  String get notifTitleFriendRequestAccepted => 'Friend request accepted';

  @override
  String get notifTitleJoinRequest => 'Request to join your group';

  @override
  String get notifTitleJoinApproved => 'You joined a group';

  @override
  String get notifTitleNewPost => 'New post';

  @override
  String get notifTitleReaction => 'New reaction';

  @override
  String get notifTitleInsightReady => 'Monthly summary ready';

  @override
  String get notifBodyFriendRequestReceived => 'Someone wants to be friends';

  @override
  String get notifBodyFriendRequestAccepted =>
      'Someone accepted your friend request';

  @override
  String get notifBodyJoinRequest => 'Someone asked to join a group you own';

  @override
  String get notifBodyJoinApproved =>
      'Your request to join a group was approved';

  @override
  String get notifBodyNewPost => 'A friend shared a payment';

  @override
  String get notifBodyReaction => 'Someone reacted to your post';

  @override
  String get notifBodyInsightReady => 'Your summary of last month is ready';

  @override
  String updateInstalled(String version, String code) {
    return 'Version $version ($code)';
  }

  @override
  String get updateCheckNow => 'Check now';

  @override
  String get updateStatusUpToDate => 'Up to date';

  @override
  String get updateStatusNotChecked => 'Not checked yet';

  @override
  String get updateStatusNoSource => 'No update source';

  @override
  String get updateStatusFailed => 'Didn\'t finish';

  @override
  String get updateLastChecked => 'Last checked';

  @override
  String get updateNever => 'Never';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateUpToDate => 'BoLui is up to date.';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String version) {
    return 'BoLui $version is ready to install.';
  }

  @override
  String get updateWhatsNew => 'What\'s new';

  @override
  String get updateDownload => 'Download and install';

  @override
  String get updateDownloading => 'Downloading the update…';

  @override
  String updateDownloadingPct(int pct) {
    return 'Downloading the update… $pct%';
  }

  @override
  String get updateInstalling => 'Installing… Confirm on the Android screen.';

  @override
  String get updateLater => 'Later';

  @override
  String get updateTryAgain => 'Try again';

  @override
  String get updateCheckFailed =>
      'Couldn\'t check for updates. Try again later.';

  @override
  String get updateInstallFailed => 'Update failed. Try again later.';

  @override
  String get updateChecksumFailed =>
      'The download is damaged (SHA-256 does not match). Nothing was installed.';

  @override
  String get updateWrongApk =>
      'The file is not this BoLui app or not the offered version. Nothing was installed.';

  @override
  String get updateAllowInstall =>
      'Allow BoLui to install apps on the Android screen, then tap Download again.';

  @override
  String get updateNotConfigured =>
      'This build doesn\'t look for updates. Install new builds from your computer.';

  @override
  String updateBanner(String version) {
    return 'Update available: BoLui $version';
  }

  @override
  String get updateRequiredNote =>
      'The server needs a newer BoLui to keep syncing. Install the update below.';

  @override
  String get privacyIntro =>
      'BoLui follows Malaysia\'s Personal Data Protection Act 2010 (PDPA). This notice says what BoLui keeps, where it is kept and who can see it.';

  @override
  String get privacyUploadedTitle => 'What is uploaded';

  @override
  String get privacyUploadedIntro =>
      'Only when you sign in and tap I agree, BoLui uploads these to your account:';

  @override
  String get privacyUploadedSocial =>
      'Your username and display name, friends, groups, and the posts you share (payment snapshot, caption, photo)';

  @override
  String get privacyStaysTitle => 'What stays on this phone';

  @override
  String get privacyWhoTitle => 'Who sees what';

  @override
  String get privacyWhoBody =>
      'Only you see the bank notification text. It is never in a post, notification, insight, crowd vote, log or analytics event; the AI reading below only reads it. Other people see only your display name, username, the posts you share with them, reactions on those posts and group leaderboard totals.';

  @override
  String get privacyAiTitle => 'AI';

  @override
  String get privacyAiBody =>
      'When you are signed in, each new payment notification\'s text is sent to BoLui\'s server and to an AI service to read the amount, the other side and a category: ILMU (YTL AI Labs, in Malaysia), or Anthropic (Claude) when ILMU does not answer. Your own names (My accounts and your profile name) are replaced with [ME] on this phone first. BoLui\'s server does not store or log the text. Signed out, nothing is sent. Monthly summaries send only the facts list (formatted numbers, category and shop names): never single payments, notification text, people\'s names, or your name or id.';

  @override
  String get privacySecurityTitle => 'Security';

  @override
  String get privacySecurityBody =>
      'Data is encrypted on the way (TLS 1.2 or newer) and on the server. Photos are private and shown through links that expire.';

  @override
  String get privacyConsentTitle => 'Your consent';

  @override
  String get privacyConsentBody =>
      'BoLui asks for I agree before the first sync. Without it nothing is uploaded and online features stay off.';

  @override
  String get privacyDeleteTitle => 'Delete your data';

  @override
  String get privacyDeleteBody =>
      'Settings, Account, Delete account removes your profile, synced payments, categories, posts, friends, groups and insights from the server within 24 hours. Payments on this phone stay.';

  @override
  String get privacyOpenAccount => 'Open Account';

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
  String get shareSheetBody =>
      'Friends see the amount, shop, category and date. Never the bank message.';

  @override
  String get socialSignInTitle => 'Friends, groups and posts';

  @override
  String get socialSignInBody =>
      'Sign in to add friends, join groups, see the leaderboard and share payments. Your payments stay on this phone until you sign in.';

  @override
  String get socialSignInButton => 'Sign in';

  @override
  String get socialRetry => 'Try again';

  @override
  String get socialAccept => 'Accept';

  @override
  String get socialDecline => 'Decline';

  @override
  String get socialCreate => 'Create';

  @override
  String get socialMore => 'More options';

  @override
  String get errOffline => 'No connection. Try again when you are online.';

  @override
  String get errServer =>
      'The server is having trouble. Try again in a moment.';

  @override
  String errGeneric(String code) {
    return 'Something went wrong ($code).';
  }

  @override
  String get errValidation =>
      'The server did not accept this. Check what you typed.';

  @override
  String get errRequestExists => 'A request is already waiting.';

  @override
  String errRequestExistsRetry(String date) {
    return 'You can ask again from $date.';
  }

  @override
  String get errAlreadyFriends => 'You are already friends.';

  @override
  String get errFriendLimitYou =>
      'You have 500 friends, the most allowed. Remove one first.';

  @override
  String get errFriendLimitThem => 'They have 500 friends, the most allowed.';

  @override
  String get errBlocked => 'You blocked this person. Unblock them first.';

  @override
  String get errFriendNotFound => 'No one found with that username or code.';

  @override
  String get errRequestGone => 'This request is no longer there.';

  @override
  String get errRequestExpired => 'This request has expired.';

  @override
  String get errGroupFull => 'This group is full (10 members).';

  @override
  String get errGroupLimitYou =>
      'You are already in 5 groups, the most allowed. Leave one first.';

  @override
  String get errGroupLimitThem =>
      'They are already in 5 groups, the most allowed.';

  @override
  String get errAlreadyMember => 'Already a member of this group.';

  @override
  String get errJoinRequestExists => 'You already asked to join this group.';

  @override
  String get errGroupCodeNotFound =>
      'No group has this code. The owner may have made a new one.';

  @override
  String get errOwnerOnly => 'Only the group owner can do this.';

  @override
  String get errForbidden => 'You can\'t do this.';

  @override
  String get errNotFound => 'This is no longer there.';

  @override
  String get errPostGone => 'This post was deleted, or you can\'t see it.';

  @override
  String get errPaymentNotSynced =>
      'This payment has not reached the server yet. Try again in a moment.';

  @override
  String get errPhotoTooLarge => 'The photo is over 5 MB. Pick a smaller one.';

  @override
  String get errUsernameRequired =>
      'Pick a username in Settings → Account first.';

  @override
  String get errRateLimited => 'Too many tries. Wait a minute and try again.';

  @override
  String get scanCameraDenied =>
      'BoLui needs the camera to scan a QR code. Allow it in Android Settings.';

  @override
  String get scanFailed => 'The camera could not start.';

  @override
  String get friendsAdd => 'Add friend';

  @override
  String get friendsAddDesc => 'By username or friend code';

  @override
  String get friendsAddBody =>
      'Search for their exact username, or type the friend code under their QR.';

  @override
  String get friendsUsernameLabel => 'Username';

  @override
  String get friendsAddShort => 'Add';

  @override
  String get friendsMyQr => 'My QR';

  @override
  String get friendsMyQrDesc => 'Let friends add you';

  @override
  String get friendsMyQrHint =>
      'Friends scan this with BoLui to send you a friend request. It holds your friend code, never your email.';

  @override
  String get friendsScan => 'Scan QR';

  @override
  String get friendsScanDesc => 'Add someone next to you';

  @override
  String get friendsScanTitle => 'Scan a friend\'s QR';

  @override
  String get friendsScanHint =>
      'Point the camera at the QR in your friend\'s BoLui (Friends → My QR).';

  @override
  String get friendsCodeInvalid => 'This is not a BoLui friend code.';

  @override
  String get friendsBlockedTitle => 'Blocked people';

  @override
  String get friendsBlockedEmpty => 'You have not blocked anyone.';

  @override
  String friendsRequestsIn(int count) {
    return 'Requests ($count)';
  }

  @override
  String friendsRequestsOut(int count) {
    return 'Sent ($count)';
  }

  @override
  String friendsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends',
      one: '1 friend',
      zero: 'Friends',
    );
    return '$_temp0';
  }

  @override
  String get friendsEmpty =>
      'No friends yet. Add one by username, friend code or QR.';

  @override
  String friendsWantsToBeFriends(String username) {
    return '@$username wants to be friends';
  }

  @override
  String friendsNowFriends(String name) {
    return 'You and $name are now friends';
  }

  @override
  String friendsRequestSent(String name) {
    return 'Friend request sent to $name';
  }

  @override
  String get friendsRequested => 'Requested';

  @override
  String get friendsTag => 'Friends';

  @override
  String get friendsRemove => 'Remove friend';

  @override
  String friendsRemoveTitle(String name) {
    return 'Remove $name from your friends?';
  }

  @override
  String get friendsRemoveBody =>
      'They are not told. You stop seeing each other\'s posts shared with friends.';

  @override
  String friendsRemoved(String name) {
    return '$name is no longer your friend';
  }

  @override
  String get friendsBlock => 'Block';

  @override
  String friendsBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get friendsBlockBody =>
      'They can\'t find you or send you requests, and you both stop seeing each other\'s posts. Your friendship ends. Shared groups stay.';

  @override
  String friendsBlocked(String name) {
    return '$name is blocked';
  }

  @override
  String get friendsUnblock => 'Unblock';

  @override
  String friendsUnblocked(String name) {
    return '$name is unblocked';
  }

  @override
  String get friendsByUsername => 'By username';

  @override
  String get friendsUsernameHint => 'username';

  @override
  String get friendsSearch => 'Search';

  @override
  String get friendsNoUser => 'No one with that username.';

  @override
  String get friendsByCode => 'By friend code';

  @override
  String get friendsCodeHint => 'e.g. K7Q2MZ9D';

  @override
  String get friendsSendShort => 'Send';

  @override
  String get friendsConfirmTitle => 'Send a friend request?';

  @override
  String get friendsConfirmBody =>
      'This code belongs to a BoLui user. They see your display name and username, and can accept or decline.';

  @override
  String get friendsCodeLabel => 'Friend code';

  @override
  String get friendsSendRequest => 'Send friend request';

  @override
  String get groupsCreate => 'Create group';

  @override
  String get groupsCreateBody =>
      'Pick a name your friends will recognise. You can rename it later.';

  @override
  String get groupsJoin => 'Join group';

  @override
  String get groupsJoinHint =>
      'Type the group code (like GRP-7KQ2) or scan its QR. The owner approves your request.';

  @override
  String get groupsScan => 'Scan QR';

  @override
  String get groupsScanTitle => 'Scan a group QR';

  @override
  String get groupsScanHint => 'Point the camera at the group QR (Group → QR).';

  @override
  String get groupsAskToJoin => 'Ask to join';

  @override
  String get groupsCodeInvalid => 'A group code looks like GRP-7KQ2.';

  @override
  String groupsJoinSent(String group) {
    return 'Request sent to $group. The owner will approve it.';
  }

  @override
  String groupsCount(int count, int max) {
    return '$count of $max groups';
  }

  @override
  String get groupsYours => 'Your groups';

  @override
  String get groupsEmpty =>
      'Create one, or ask to join with a code from a friend.';

  @override
  String get groupsEmptyTitle => 'No groups yet';

  @override
  String get groupNameLabel => 'Group name';

  @override
  String get groupNameTooLong => 'At most 40 characters.';

  @override
  String groupMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String groupMembersTitle(int count, int max) {
    return 'Members ($count of $max)';
  }

  @override
  String get groupOwnerTag => 'Owner';

  @override
  String groupYou(String name) {
    return '$name (you)';
  }

  @override
  String get groupNotFound =>
      'This group is gone, or you are no longer a member.';

  @override
  String get groupCodeLabel => 'Group code';

  @override
  String get groupCodeHint =>
      'Share the code or QR. People ask to join with it; you approve.';

  @override
  String get groupCopyCode => 'Copy code';

  @override
  String get groupCodeCopied => 'Code copied';

  @override
  String get groupShowQr => 'Show QR';

  @override
  String get groupQrHint => 'Scan with BoLui: Groups → Join group → Scan QR.';

  @override
  String groupShareText(String name, String code) {
    return 'Join my BoLui group $name with the code $code.';
  }

  @override
  String groupRequestsTitle(int count) {
    return 'Asking to join ($count)';
  }

  @override
  String get groupApprove => 'Approve';

  @override
  String groupApproved(String name) {
    return '$name joined the group';
  }

  @override
  String get groupRemoveMember => 'Remove from group';

  @override
  String groupRemoveTitle(String name, String group) {
    return 'Remove $name from $group?';
  }

  @override
  String get groupRemoveBody =>
      'They see once that they were removed. They can ask to join again with the code.';

  @override
  String groupMemberRemoved(String name) {
    return '$name was removed';
  }

  @override
  String get groupLeave => 'Leave group';

  @override
  String groupLeaveTitle(String group) {
    return 'Leave $group?';
  }

  @override
  String get groupLeaveBody =>
      'You stop seeing the group\'s posts and leaderboard. You can ask to join again with the code.';

  @override
  String get groupLeaveOwnerBody =>
      'You are the owner. The member who joined earliest becomes the owner. If you are the last member, the group is deleted.';

  @override
  String groupLeft(String group) {
    return 'You left $group';
  }

  @override
  String get groupRename => 'Rename group';

  @override
  String get groupNewCode => 'Make a new code';

  @override
  String get groupNewCodeTitle => 'Make a new group code?';

  @override
  String groupNewCodeBody(String code) {
    return '$code stops working. Requests already sent stay.';
  }

  @override
  String get groupNewCodeDone => 'New code made';

  @override
  String groupRemovedNotice(String group) {
    return 'You were removed from $group';
  }

  @override
  String get leaderboardTitle => 'Leaderboard';

  @override
  String leaderboardSoFar(String month) {
    return '$month (so far)';
  }

  @override
  String get leaderboardNoPayments => 'No payments yet this month';

  @override
  String get feedEmpty =>
      'Posts from friends and groups show here for 24 hours. Share a payment from its screen to post yours.';

  @override
  String get feedEmptyTitle => 'No posts in the last 24 hours';

  @override
  String get feedLoadFailed => 'Couldn\'t load posts';

  @override
  String get postTitle => 'Post';

  @override
  String get postPhotoFailed => 'Photo not loaded. Tap to try again.';

  @override
  String get postDeleteTitle => 'Delete this post?';

  @override
  String get postDeleteBody => 'It disappears for everyone. The payment stays.';

  @override
  String get postDeleted => 'Post deleted';

  @override
  String get postWhoReacted => 'Who reacted';

  @override
  String get postNoReactions => 'No reactions yet.';

  @override
  String get reactionLike => 'Like';

  @override
  String get reactionWow => 'Wow';

  @override
  String get reactionSame => 'Same';

  @override
  String get reactionOuch => 'Ouch';

  @override
  String get reactionSmart => 'Smart';

  @override
  String get sharePhoto => 'Photo (optional)';

  @override
  String get shareCamera => 'Camera';

  @override
  String get shareGallery => 'Gallery';

  @override
  String get shareRemovePhoto => 'Remove photo';

  @override
  String get sharePhotoFailed =>
      'This photo could not be used. Try another one.';

  @override
  String get shareCaption => 'Caption (optional)';

  @override
  String get shareCaptionHint => 'Say something about it';

  @override
  String shareCaptionTooLong(int max) {
    return 'At most $max characters.';
  }

  @override
  String get shareAudience => 'Who sees it';

  @override
  String get shareNoAudience => 'Pick Friends or at least one group.';

  @override
  String get shareOwnTransfer => 'Own transfers can\'t be shared.';

  @override
  String get sharePost => 'Post';

  @override
  String get sharePosted => 'Posted';

  @override
  String get shareAlreadyShared => 'Already shared';

  @override
  String get shareAlreadySharedBody => 'Posting again makes a second post.';

  @override
  String get shareViewPost => 'View post';

  @override
  String get deleteAlsoPostTitle => 'Also delete the post?';

  @override
  String get deleteAlsoPostBody =>
      'You shared this payment. The post is a copy and stays unless you delete it too.';

  @override
  String get deleteKeepPost => 'Keep post';

  @override
  String get deletePostToo => 'Delete post';

  @override
  String get deletePostFailed =>
      'The post could not be deleted. Delete it from the feed when you are online.';

  @override
  String get bucketNeeds => 'Needs';

  @override
  String get bucketWants => 'Wants';

  @override
  String get bucketSavings => 'Savings';

  @override
  String get fieldBucket => 'Bucket';

  @override
  String get fieldName => 'Name';

  @override
  String get countsAsIncome => 'Counts as income';

  @override
  String get countsAsIncomeHint =>
      'Money in this category is part of your income.';

  @override
  String get notIncome => 'Not income';

  @override
  String get worksLike => 'Works like…';

  @override
  String worksLikeValue(String name) {
    return 'Works like $name';
  }

  @override
  String get worksLikeNone => 'Personal (no link)';

  @override
  String get worksLikeHint =>
      'Links it to a default category for crowd and AI suggestions and group tabs. Without it, the category is personal.';

  @override
  String get archivedLabel => 'Archived';

  @override
  String get archive => 'Archive';

  @override
  String get restore => 'Restore';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get defaultCategoryNote =>
      'Default category: it can be renamed, not deleted.';

  @override
  String get bucketAllMonths =>
      'Moving a category to another bucket changes every month, past ones too.';

  @override
  String get categoryNameEmpty => 'Enter a name.';

  @override
  String categoryNameTooLong(int max) {
    return 'Use at most $max characters.';
  }

  @override
  String get categoryNameTaken => 'You already have a category with this name.';

  @override
  String categoryArchived(String name) {
    return '$name archived';
  }

  @override
  String categoryAdded(String name) {
    return '$name added';
  }

  @override
  String get myAccountsBody =>
      'Names your own transfers show, such as your full name as banks print it, or “TNG EWALLET”. Payments to or from these are own transfers.';

  @override
  String get myAccountsEmpty => 'No accounts yet.';

  @override
  String get addMyAccount => 'Add account';

  @override
  String get myAccountNameHint => 'Name as the bank shows it';

  @override
  String get myAccountExists => 'That name is already in My accounts.';

  @override
  String myAccountRemoved(String label) {
    return 'Removed $label';
  }

  @override
  String get remove => 'Remove';

  @override
  String get counterpartyKind => 'Shop or person';

  @override
  String get thisIsAShop => 'This is a shop';

  @override
  String get thisIsAPerson => 'This is a person';

  @override
  String get counterpartyKindHint =>
      'Only shops are used for crowd suggestions.';

  @override
  String planMonthSoFar(String month) {
    return '$month so far';
  }

  @override
  String get planIncome => 'Income';

  @override
  String get planNoIncome => 'No income recorded this month.';

  @override
  String planCategoriseIncome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Categorise $count payments to see your full income',
      one: 'Categorise 1 payment to see your full income',
    );
    return '$_temp0';
  }

  @override
  String get statusOnTrack => 'on track';

  @override
  String get statusClose => 'close to limit';

  @override
  String statusOverBy(String amount) {
    return 'over by $amount';
  }

  @override
  String statusShortBy(String amount) {
    return 'short by $amount';
  }

  @override
  String planSpentOfTarget(String spent, String target) {
    return '$spent of $target';
  }

  @override
  String planOfTarget(String target) {
    return 'of $target target';
  }

  @override
  String planUsedPct(int pct) {
    return '$pct%';
  }

  @override
  String planUsedPctOver(int pct) {
    return '>$pct%';
  }

  @override
  String get planNoCategoriesYet =>
      'Categories show up here once this month has payments.';

  @override
  String planUncategorized(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uncategorised payments',
      one: '1 uncategorised payment',
    );
    return '$_temp0';
  }

  @override
  String get categorise => 'Categorise';

  @override
  String get planSpending => 'Spending';

  @override
  String get planLeftover => 'Savings (leftover)';

  @override
  String planOverByAmount(String amount) {
    return 'Over by $amount';
  }

  @override
  String get editTargets => 'Edit targets';

  @override
  String get targetsBody => 'Parts of your income, in whole percent.';

  @override
  String get targetsMustAddUp => 'The three parts must add up to 100%.';

  @override
  String targetsTotal(int pct) {
    return 'Total $pct%';
  }

  @override
  String get targetsSaved => 'Targets saved';

  @override
  String get homePlanTitle => 'Plan';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get planAddIncome => 'Add your income to see your plan.';

  @override
  String get planBucketsTitle => 'Buckets';

  @override
  String get planCategoriesTitle => 'Categories';

  @override
  String planNoCategorySpend(String bucket) {
    return 'Nothing in $bucket this month.';
  }

  @override
  String planPaymentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments',
      one: '1 payment',
    );
    return '$_temp0';
  }

  @override
  String planShareOfBucket(int pct, String bucket) {
    return '$pct% of $bucket';
  }

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInHeading => 'Sign in to BoLui';

  @override
  String get signInIntro =>
      'Sync your payments and use friends, groups and AI suggestions. Capture, Check payments and your plan work without an account.';

  @override
  String get signInEmailLabel => 'Email';

  @override
  String get signInEmailHint => 'you@example.com';

  @override
  String get signInSendCode => 'Continue';

  @override
  String signInLegal(String link) {
    return 'We\'ll email you a one-time code. By continuing you agree to the $link.';
  }

  @override
  String get signInVerifyTitle => 'Verify your email';

  @override
  String get signInCodeLabel => 'Enter code';

  @override
  String signInCodeSent(String email) {
    return 'Enter the 6-digit code we sent to $email.';
  }

  @override
  String get signInGoBack => 'Go back';

  @override
  String get signInCodeResent => 'We sent a new code.';

  @override
  String get signInClerkMissing => 'Sign-in is not set up in this build.';

  @override
  String get signInErrorCode => 'That code is wrong or has expired.';

  @override
  String get signInErrorFailed => 'Sign-in didn\'t work. Try again.';

  @override
  String get signInExpired =>
      'You were signed out. Sign in again to keep syncing.';

  @override
  String get signedInDone => 'You\'re signed in.';

  @override
  String get errorNetwork =>
      'Can\'t reach the server. Check your connection and try again.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get errorValidation => 'The server didn\'t accept this.';

  @override
  String get errorWrongEnvironment => 'This build points at the wrong server.';

  @override
  String get errorUsernameTooSoon =>
      'You can change your username once every 30 days.';

  @override
  String get diffAccountTitle => 'Remove this phone\'s data first?';

  @override
  String get diffAccountBody =>
      'This phone has payments and settings from another account. Remove them, or keep them and merge them into this account.';

  @override
  String get diffAccountRemove => 'Remove this phone\'s data';

  @override
  String get diffAccountRemoveBody =>
      'Payments and settings from the other account are deleted from this phone. This account\'s data downloads.';

  @override
  String get diffAccountKeep => 'Keep and merge';

  @override
  String get diffAccountKeepBody =>
      'Payments and settings on this phone are uploaded into this account, even though they came from another account.';

  @override
  String get consentTitle => 'What BoLui uploads';

  @override
  String get consentIntro => 'To sync, BoLui uploads these to your account:';

  @override
  String get consentPayments =>
      'Saved payments, including the bank notification text';

  @override
  String get consentCategories => 'Your categories and buckets';

  @override
  String get consentSettings =>
      'Settings: your plan targets, My accounts and shop or person choices';

  @override
  String get consentStays =>
      'Waiting payments, the notification log and dropped notifications stay on this phone. Only the text of each new payment notification is sent to BoLui\'s server and to ILMU (YTL AI Labs, in Malaysia) for AI reading, or to Anthropic when ILMU does not answer, with your own names hidden as [ME]; it is not stored there.';

  @override
  String get consentPrivacy =>
      'Only you can see the notification text. Signed out, nothing is sent for AI reading. You can delete your account at any time in Settings.';

  @override
  String get consentSetupTitle => 'Complete your setup';

  @override
  String get consentStepEmail => 'Verify your email';

  @override
  String get consentStepAgree => 'Agree to upload';

  @override
  String get consentStepAgreeBody =>
      'Payments, categories and settings sync to your account';

  @override
  String get consentStepProfile => 'Pick a username';

  @override
  String get consentAgree => 'I agree';

  @override
  String get consentDecline => 'Not now';

  @override
  String get profileTitle => 'Pick a username';

  @override
  String get profileUsernameLabel => 'Username';

  @override
  String get profileUsernameHelp =>
      '3–20 of a–z, 0–9, _ and ., starting with a letter.';

  @override
  String get usernameAvailable => 'Available';

  @override
  String get usernameTaken => 'That username is taken.';

  @override
  String get usernameInvalid =>
      'Use 3–20 of a–z, 0–9, _ and ., starting with a letter.';

  @override
  String get usernameChecking => 'Checking…';

  @override
  String get profileDisplayNameLabel => 'Display name';

  @override
  String get profileDisplayNameHelp =>
      'Friends and group members see your display name and username.';

  @override
  String get displayNameInvalid => 'Use 1–40 characters.';

  @override
  String get profileContinue => 'Continue';

  @override
  String get accountSignedOut =>
      'You\'re not signed in. Everything on this phone works without an account.';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountUsername => 'Username';

  @override
  String get accountDisplayName => 'Display name';

  @override
  String get accountEmail => 'Email';

  @override
  String get accountChangeUsername => 'Change username';

  @override
  String accountUsernameNextChange(String date) {
    return 'You can change it again on $date.';
  }

  @override
  String get accountProfileSection => 'Profile';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignOutTitle => 'Sign out of BoLui?';

  @override
  String get accountSignOutBody =>
      'Your payments stay on this phone. Sync stops until you sign in again.';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteBody =>
      'Within 24 hours the server deletes your profile, synced payments, categories, posts, friends, groups and insights. Payments on this phone stay. Type your username to confirm.';

  @override
  String get accountDeleteConfirm => 'Delete account';

  @override
  String get accountDeleteStarted => 'Your account is being deleted.';

  @override
  String get accountSaved => 'Saved';

  @override
  String get syncSignedOut => 'Sign in to sync this phone.';

  @override
  String get syncLastPush => 'Last upload';

  @override
  String get syncLastPull => 'Last download';

  @override
  String get syncLastSuccess => 'Last successful sync';

  @override
  String get syncNever => 'Never';

  @override
  String get syncPending => 'Waiting to upload';

  @override
  String get syncIssues => 'Sync issues';

  @override
  String get syncHistorySection => 'History';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String get syncUpToDate => 'Up to date';

  @override
  String syncRetryAt(String time) {
    return 'No connection. Trying again at $time.';
  }

  @override
  String syncFailed(String code) {
    return 'Sync stopped ($code).';
  }

  @override
  String get syncIssuesEmpty => 'No sync issues.';

  @override
  String get syncIssueRetry => 'Retry';

  @override
  String get syncIssueDiscard => 'Discard';

  @override
  String get syncIssueDiscardBody =>
      'This change will not be uploaded. The phone keeps its copy. Discard it?';

  @override
  String get syncEntityPayment => 'Payment';

  @override
  String get syncEntityCategory => 'Category';

  @override
  String get syncEntityPlanTargets => 'Plan targets';

  @override
  String get syncEntityMyAccount => 'My account';

  @override
  String get syncEntityOverride => 'Shop or person setting';

  @override
  String get syncErrorValidation => 'The server did not accept this change.';

  @override
  String get syncErrorIdConflict => 'This record belongs to another account.';

  @override
  String syncErrorOther(String code) {
    return 'Error $code';
  }

  @override
  String get updateRequiredBanner => 'Update the app to keep syncing';

  @override
  String get clockSkewBanner => 'Your phone\'s clock is off';

  @override
  String aboutAppVersion(String version, String code) {
    return 'Version $version ($code)';
  }

  @override
  String get numberPadBackspace => 'Delete digit';

  @override
  String insightsSpentIn(String month) {
    return 'Spent in $month';
  }

  @override
  String insightsLessThan(String amount, String percent, String month) {
    return '$amount ($percent) less than $month';
  }

  @override
  String insightsMoreThan(String amount, String percent, String month) {
    return '$amount ($percent) more than $month';
  }

  @override
  String insightsSameAs(String month) {
    return 'About the same as $month';
  }

  @override
  String insightsPercentLess(String percent, String month) {
    return '$percent less than $month';
  }

  @override
  String insightsPercentMore(String percent, String month) {
    return '$percent more than $month';
  }

  @override
  String insightsInMonth(String amount, String month) {
    return '$amount in $month';
  }

  @override
  String get insightsMonthsTitle => 'Summaries';

  @override
  String get insightsSpent => 'Spent';

  @override
  String get insightsFactBuckets => 'Buckets';

  @override
  String get insightsFactSavingsRate => 'Savings rate';

  @override
  String get insightsFactCategories => 'Categories';

  @override
  String get insightsFactTopShops => 'Top shops';

  @override
  String get insightsFactSmallPayments => 'Small payments';

  @override
  String get insightsFactBills => 'Bills and subscriptions';

  @override
  String get insightsFactWeekends => 'Weekends';

  @override
  String get insightsFactLargest => 'Largest payment';

  @override
  String get insightsFactNoCategory => 'No category';

  @override
  String get insightsFactLeaderboard => 'Leaderboard';

  @override
  String get insightsFactIncome => 'Income';

  @override
  String get insightsFactOther => 'Fact';

  @override
  String get stateOfflineTitle => 'You\'re offline';

  @override
  String get stateErrorTitle => 'Something went wrong';

  @override
  String get friendsEmptyTitle => 'No friends yet';

  @override
  String get friendsEmptyBody => 'Add one by username, friend code or QR.';

  @override
  String get groupNotFoundTitle => 'Group not found';

  @override
  String get insightsEmptyBody =>
      'BoLui writes one on the 1st of each month for the month before.';

  @override
  String get friendsBlockedEmptyTitle => 'No one blocked';

  @override
  String get friendsCodeInvalidTitle => 'Code not recognised';

  @override
  String get syncIssuesEmptyTitle => 'No sync issues';

  @override
  String get syncIssuesEmptyBody =>
      'Changes the server could not accept show here.';

  @override
  String get logEmptyBody => 'Notifications from your payment apps show here.';

  @override
  String get activityAllTime => 'All time';

  @override
  String get activityEmptyBody => 'Payments show up here after you check them.';

  @override
  String get activityNoResultsBody => 'Try another shop, note or category.';

  @override
  String get activityClearFilters => 'Clear filters';

  @override
  String get addPaymentDate => 'Date';

  @override
  String get addPaymentNamePlaceholder => 'Add a name';

  @override
  String activityChartDay(String day, String amount) {
    return '$day: $amount';
  }

  @override
  String get meInsightsCardBody =>
      'See how each month compared and where your money went.';

  @override
  String get meInsightsAction => 'View insights';

  @override
  String settingsFooterVersion(String version) {
    return 'BoLui $version';
  }

  @override
  String settingsFooterUserId(String id) {
    return 'User ID $id';
  }

  @override
  String get notifPostsSection => 'Posts';

  @override
  String get notifTrackingStopped => 'Payment tracking stopped';

  @override
  String get notifTrackingStoppedHint =>
      'From this phone when BoLui stops reading notifications';

  @override
  String get notifAlwaysOn => 'Always on';

  @override
  String get signInUseDifferentEmail => 'Use a different email';

  @override
  String get consentStaysWaiting => 'Payments waiting to be checked';

  @override
  String get consentStaysLog => 'The notification log';

  @override
  String get consentStaysDropped => 'Dropped notifications';

  @override
  String get consentAiNote =>
      'Only the text of each new payment notification is sent to BoLui\'s server and to ILMU (YTL AI Labs, in Malaysia) for AI reading, or to Anthropic when ILMU does not answer, with your own names hidden as [ME]. It is not stored there.';

  @override
  String get updateBannerAction => 'View update';

  @override
  String get homeLeftToSpend => 'Left to spend';

  @override
  String get homeOverLimit => 'Over this month\'s limit';

  @override
  String homeSpentOfLimit(String spent, String limit) {
    return '$spent spent of your $limit limit';
  }

  @override
  String homeAllowanceSpent(String amount) {
    return '$amount spent';
  }

  @override
  String homeAllowanceLimit(String amount) {
    return '$amount limit';
  }

  @override
  String get homeToday => 'Today';

  @override
  String get homeNothingSpent => 'Nothing spent this month yet';

  @override
  String get homeAddIncome => 'Add income to see what\'s left';

  @override
  String get homeShowSpent => 'Show what you spent';

  @override
  String get homeShowLeft => 'Show what\'s left to spend';

  @override
  String get planLeftThisMonth => 'Left of your income';

  @override
  String planLeftIn(String month) {
    return 'Left of $month\'s income';
  }

  @override
  String planSpentIn(String month) {
    return 'Spent in $month';
  }

  @override
  String get planOverIncome => 'Spent over your income';

  @override
  String planOfIncome(String amount) {
    return 'of $amount income';
  }

  @override
  String get planSaved => 'Saved';

  @override
  String get planLeft => 'Left';

  @override
  String planLeftAmount(String amount) {
    return '$amount left';
  }

  @override
  String get planEmptyBody =>
      'Once payments come in, this shows how your income splits into Needs, Wants and Savings.';

  @override
  String get errPhotoUpload =>
      'The photo couldn\'t be uploaded. Try again, or remove it and post without a photo.';

  @override
  String monthToNow(String start) {
    return '$start – Now';
  }

  @override
  String get homeFeedTitle => 'From friends';

  @override
  String get monthPickerTitle => 'Pick a month';

  @override
  String get monthPickerHint => 'Pick another month';

  @override
  String get meSocialSection => 'Social';

  @override
  String myPostsGroupsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups you left',
      one: '1 group you left',
    );
    return '$_temp0';
  }

  @override
  String myPostsSharedWith(String audience) {
    return 'Shared with $audience';
  }

  @override
  String get myPostsNoReactions => 'No reactions yet';

  @override
  String get myPostsOptions => 'Post options';

  @override
  String get myPostsView => 'View post';

  @override
  String get myPostsDelete => 'Delete post';

  @override
  String get profilePhotoTitle => 'Profile photo';

  @override
  String get profilePhotoBody =>
      'Friends and group members see it next to your name.';

  @override
  String get profilePhotoChange => 'Change profile photo';

  @override
  String get profilePhotoChoose => 'Choose photo';

  @override
  String get profilePhotoTake => 'Take photo';

  @override
  String get profilePhotoRemove => 'Remove photo';

  @override
  String get profilePhotoSaved => 'Profile photo updated';

  @override
  String get profilePhotoRemoved => 'Profile photo removed';

  @override
  String get profilePhotoUploading => 'Uploading your photo';

  @override
  String get profilePhotoUploadFailed =>
      'The photo couldn\'t be uploaded. Try again.';

  @override
  String get profilePhotoView => 'View photo';

  @override
  String get photoCropTitle => 'Crop photo';

  @override
  String get photoCropPortrait => 'Portrait';

  @override
  String get photoCropLandscape => 'Landscape';

  @override
  String get photoCropSquare => 'Square';

  @override
  String get photoCropDone => 'Use photo';

  @override
  String get photoViewerFailed => 'Photo not loaded.';

  @override
  String get postPhotoOpen => 'Open photo';

  @override
  String get yourPostsTitle => 'Your posts';

  @override
  String postHoursLeft(int hours) {
    return '${hours}h left';
  }

  @override
  String postMinutesLeft(int minutes) {
    return '${minutes}m left';
  }

  @override
  String get archiveTitle => 'Archive';

  @override
  String get archiveRowBody => 'Your posts after their 24 hours';

  @override
  String get archiveEmptyTitle => 'Nothing in your archive';

  @override
  String get archiveEmptyBody =>
      'Your posts move here after 24 hours, when friends and groups no longer see them.';

  @override
  String get archiveLoadFailed => 'Couldn\'t load your archive';

  @override
  String get shareVisibleFor =>
      'Friends and groups see it for 24 hours. Then it moves to your archive.';

  @override
  String get devDataSection => 'Data';

  @override
  String get devResetTitle => 'Delete all data';

  @override
  String get devResetDescription =>
      'On this phone and the server. Your account stays.';

  @override
  String get devResetSheetTitle => 'Delete all data?';

  @override
  String get devResetSheetBody =>
      'Your payments, waiting payments, posts and their photos, profile photo, friends, groups, insights, inbox, categories and plan are deleted from this phone and the server. Your account, username and consent stay, as if you had just signed up. This can\'t be undone.';

  @override
  String get devResetSheetBodyOffline =>
      'You\'re not signed in, so only this phone\'s data is deleted: payments, waiting payments, categories and plan. This can\'t be undone.';

  @override
  String get devResetConfirm => 'Delete all data';

  @override
  String get devResetDeleting => 'Deleting…';

  @override
  String get devResetProgressTitle => 'Deleting your data';

  @override
  String get devResetStepServer => 'Deleting from the server';

  @override
  String get devResetStepPhone => 'Clearing this phone';

  @override
  String get devResetStepSync => 'Syncing';

  @override
  String get devResetDone => 'All data deleted';

  @override
  String get devFillTitle => 'Fill with sample data';

  @override
  String get devFillDescription =>
      'Payments of a student in Sunway, for a range of 2026';

  @override
  String get devFillSheetTitle => 'Fill with sample data';

  @override
  String get devFillSheetBody =>
      'Salary, rent, food, groceries, Grab, bills, shopping, savings, and meals split with friends. Only payments not here yet are added, and they sync to your account. Delete all data removes them.';

  @override
  String get devFillConfirm => 'Add sample data';

  @override
  String get devFillProgressTitle => 'Adding sample payments';

  @override
  String devFillAdding(String done, String total) {
    return 'Adding payments… $done of $total';
  }

  @override
  String devFillSyncing(String done, String total) {
    return 'Syncing… $done of $total';
  }

  @override
  String devFillDoneNotSynced(String count) {
    return '$count payments added. They sync next time you\'re online.';
  }

  @override
  String get devFillExists => 'This range already has its sample data.';

  @override
  String get devWaitingTitle => 'Add 3–5 waiting payments';

  @override
  String get devWaitingDescription =>
      'Cards to check, read like real notifications';

  @override
  String devWaitingDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments to check',
      one: '1 payment to check',
      zero: 'No new payments to check',
    );
    return '$_temp0';
  }

  @override
  String get devFillYear => 'Whole 2026';

  @override
  String get devFillThreeMonths => 'Last 3 months';

  @override
  String get devFillMonth => 'Last month';

  @override
  String devFillRange(String start) {
    return '$start – Now';
  }

  @override
  String devFillDoneSignedOut(String count) {
    return '$count payments added. Sign in to sync them and get insights.';
  }

  @override
  String devFillDoneInsights(String count, int insights) {
    String _temp0 = intl.Intl.pluralLogic(
      insights,
      locale: localeName,
      other: '$insights insights written',
      one: '1 insight written',
      zero: 'no insights written',
    );
    return '$count payments added, $_temp0';
  }

  @override
  String devFillInsightsFailed(String count, String reason) {
    return '$count payments added, but insights stopped: $reason';
  }

  @override
  String get devInsightsTitle => 'Generate insights';

  @override
  String get devInsightsDescription =>
      'Last month and this month, written by AI now';

  @override
  String get devInsightsProgressTitle => 'AI insights';

  @override
  String get devInsightsSyncing => 'Syncing payments…';

  @override
  String devInsightsWriting(int current, int total) {
    return 'Generating insights $current/$total…';
  }

  @override
  String devInsightsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count insights written',
      one: '1 insight written',
      zero: 'No payments to write insights from',
    );
    return '$_temp0';
  }

  @override
  String get devInsightsSignedOut => 'Sign in to generate insights.';

  @override
  String devInsightsNotSynced(String reason) {
    return 'Payments did not sync, so no insights were written. $reason';
  }

  @override
  String devInsightsFailed(String reason) {
    return 'Insights stopped: $reason';
  }

  @override
  String get devInsightsAiUnavailable =>
      'The AI could not write the summary. Try again later.';

  @override
  String get devInsightsRateLimited =>
      'Insights can be generated 15 times an hour. Try again later.';
}
