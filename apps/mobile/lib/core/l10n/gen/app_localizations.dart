import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Saku'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Every ringgit, one swipe.'**
  String get tagline;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get navActivity;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navSocial.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get navSocial;

  /// No description provided for @navMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get navMe;

  /// No description provided for @envBanner.
  ///
  /// In en, this message translates to:
  /// **'{env} · {host}'**
  String envBanner(String env, String host);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @placeholderBody.
  ///
  /// In en, this message translates to:
  /// **'This part of Saku is still being built.'**
  String get placeholderBody;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Saku could not load your data. Close Saku and open it again.'**
  String get loadFailed;

  /// No description provided for @trackingOn.
  ///
  /// In en, this message translates to:
  /// **'Tracking payments'**
  String get trackingOn;

  /// No description provided for @trackingOff.
  ///
  /// In en, this message translates to:
  /// **'Tracking stopped'**
  String get trackingOff;

  /// No description provided for @trackingFix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get trackingFix;

  /// No description provided for @trackingNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Turn on notification access so Saku can read payments.'**
  String get trackingNoAccess;

  /// No description provided for @waitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment to check} other{{count} payments to check}}'**
  String waitingCount(int count);

  /// No description provided for @latestPayments.
  ///
  /// In en, this message translates to:
  /// **'Latest payments'**
  String get latestPayments;

  /// No description provided for @noPaymentsYet.
  ///
  /// In en, this message translates to:
  /// **'No payments yet. They show up here after you check them.'**
  String get noPaymentsYet;

  /// No description provided for @addPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get addPayment;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @ownTransfer.
  ///
  /// In en, this message translates to:
  /// **'Own transfer'**
  String get ownTransfer;

  /// No description provided for @uncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get uncategorized;

  /// No description provided for @unknownShop.
  ///
  /// In en, this message translates to:
  /// **'Unknown shop'**
  String get unknownShop;

  /// No description provided for @checkPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Check payments'**
  String get checkPaymentsTitle;

  /// No description provided for @checkCounter.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}'**
  String checkCounter(int index, int total);

  /// No description provided for @spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @notAPayment.
  ///
  /// In en, this message translates to:
  /// **'Not a payment'**
  String get notAPayment;

  /// No description provided for @savePayment.
  ///
  /// In en, this message translates to:
  /// **'Save payment'**
  String get savePayment;

  /// No description provided for @saveAll.
  ///
  /// In en, this message translates to:
  /// **'Save all'**
  String get saveAll;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @paymentSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Payment saved: {what}'**
  String paymentSavedSnack(String what);

  /// No description provided for @notAPaymentSnack.
  ///
  /// In en, this message translates to:
  /// **'Not a payment: {what}'**
  String notAPaymentSnack(String what);

  /// No description provided for @allSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count} payments saved'**
  String allSavedSnack(int count);

  /// No description provided for @alreadySaved.
  ///
  /// In en, this message translates to:
  /// **'Already saved, so it was not added again.'**
  String get alreadySaved;

  /// No description provided for @directionUnclear.
  ///
  /// In en, this message translates to:
  /// **'Spent or received? Pick one to save.'**
  String get directionUnclear;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get allCaughtUp;

  /// No description provided for @allCaughtUpBody.
  ///
  /// In en, this message translates to:
  /// **'No payments to check.'**
  String get allCaughtUpBody;

  /// No description provided for @backHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backHome;

  /// No description provided for @youUsuallyPick.
  ///
  /// In en, this message translates to:
  /// **'You usually pick'**
  String get youUsuallyPick;

  /// No description provided for @mostPeoplePick.
  ///
  /// In en, this message translates to:
  /// **'Most people pick'**
  String get mostPeoplePick;

  /// No description provided for @youPicked.
  ///
  /// In en, this message translates to:
  /// **'You picked'**
  String get youPicked;

  /// No description provided for @suggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get suggested;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More…'**
  String get more;

  /// No description provided for @myOwnMoney.
  ///
  /// In en, this message translates to:
  /// **'My own money'**
  String get myOwnMoney;

  /// No description provided for @ownTransferHint.
  ///
  /// In en, this message translates to:
  /// **'Left out of income and spending'**
  String get ownTransferHint;

  /// No description provided for @addToMyAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {name} to My accounts?'**
  String addToMyAccountsTitle(String name);

  /// No description provided for @addToMyAccountsBody.
  ///
  /// In en, this message translates to:
  /// **'Payments to or from this name will count as own transfers.'**
  String get addToMyAccountsBody;

  /// No description provided for @addedToMyAccounts.
  ///
  /// In en, this message translates to:
  /// **'Added to My accounts'**
  String get addedToMyAccounts;

  /// No description provided for @fromApp.
  ///
  /// In en, this message translates to:
  /// **'From {app}'**
  String fromApp(String app);

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @fieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get fieldAmount;

  /// No description provided for @fieldShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get fieldShop;

  /// No description provided for @fieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// No description provided for @fieldDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get fieldDateTime;

  /// No description provided for @fieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fieldNote;

  /// No description provided for @fieldType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get fieldType;

  /// No description provided for @fieldSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get fieldSource;

  /// No description provided for @shopHint.
  ///
  /// In en, this message translates to:
  /// **'Shop or person'**
  String get shopHint;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get noteHint;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero'**
  String get invalidAmount;

  /// No description provided for @categorySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a category'**
  String get categorySheetTitle;

  /// No description provided for @mostUsed.
  ///
  /// In en, this message translates to:
  /// **'Most used'**
  String get mostUsed;

  /// No description provided for @allCategoriesLabel.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategoriesLabel;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @activityMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get activityMonth;

  /// No description provided for @activityAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get activityAll;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search shop or note'**
  String get searchHint;

  /// No description provided for @filterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterCategory;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No payments match.'**
  String get noResults;

  /// No description provided for @spentTotal.
  ///
  /// In en, this message translates to:
  /// **'Spent {amount}'**
  String spentTotal(String amount);

  /// No description provided for @receivedTotal.
  ///
  /// In en, this message translates to:
  /// **'Received {amount}'**
  String receivedTotal(String amount);

  /// No description provided for @paymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentTitle;

  /// No description provided for @sourceManual.
  ///
  /// In en, this message translates to:
  /// **'Added by hand'**
  String get sourceManual;

  /// No description provided for @sourceNotification.
  ///
  /// In en, this message translates to:
  /// **'From {app} notification'**
  String sourceNotification(String app);

  /// No description provided for @rawNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification text'**
  String get rawNotification;

  /// No description provided for @hideFromLeaderboards.
  ///
  /// In en, this message translates to:
  /// **'Hide from leaderboards'**
  String get hideFromLeaderboards;

  /// No description provided for @hideFromLeaderboardsHint.
  ///
  /// In en, this message translates to:
  /// **'Still counts in your own totals'**
  String get hideFromLeaderboardsHint;

  /// No description provided for @ownTransferSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Left out of income, spending and leaderboards'**
  String get ownTransferSwitchHint;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @deletePaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment?'**
  String get deletePaymentTitle;

  /// No description provided for @deletePaymentBody.
  ///
  /// In en, this message translates to:
  /// **'It is removed from your totals.'**
  String get deletePaymentBody;

  /// No description provided for @paymentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Payment deleted'**
  String get paymentDeleted;

  /// No description provided for @paymentNotFound.
  ///
  /// In en, this message translates to:
  /// **'This payment is gone.'**
  String get paymentNotFound;

  /// No description provided for @changeAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Also change the past {count} payments to {name}?'**
  String changeAllTitle(int count, String name);

  /// No description provided for @changeAll.
  ///
  /// In en, this message translates to:
  /// **'Change all'**
  String get changeAll;

  /// No description provided for @onlyThisOne.
  ///
  /// In en, this message translates to:
  /// **'Only this one'**
  String get onlyThisOne;

  /// No description provided for @pastChanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more payment changed} other{{count} more payments changed}}'**
  String pastChanged(int count);

  /// No description provided for @categoryChanged.
  ///
  /// In en, this message translates to:
  /// **'Category changed'**
  String get categoryChanged;

  /// No description provided for @addPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get addPaymentTitle;

  /// No description provided for @paymentAdded.
  ///
  /// In en, this message translates to:
  /// **'Payment added'**
  String get paymentAdded;

  /// No description provided for @notificationLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification log'**
  String get notificationLogTitle;

  /// No description provided for @logEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet. Notifications from your payment apps show here.'**
  String get logEmpty;

  /// No description provided for @logFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get logFilterAll;

  /// No description provided for @logFilterWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get logFilterWaiting;

  /// No description provided for @logFilterNotPayment.
  ///
  /// In en, this message translates to:
  /// **'Not a payment'**
  String get logFilterNotPayment;

  /// No description provided for @logFilterNoText.
  ///
  /// In en, this message translates to:
  /// **'No text'**
  String get logFilterNoText;

  /// No description provided for @dispWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting in Check payments'**
  String get dispWaiting;

  /// No description provided for @dispPending.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get dispPending;

  /// No description provided for @dispAllowlist.
  ///
  /// In en, this message translates to:
  /// **'App not ticked'**
  String get dispAllowlist;

  /// No description provided for @dispNoRule.
  ///
  /// In en, this message translates to:
  /// **'No amount found'**
  String get dispNoRule;

  /// No description provided for @dispDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get dispDuplicate;

  /// No description provided for @dispSummary.
  ///
  /// In en, this message translates to:
  /// **'Group summary'**
  String get dispSummary;

  /// No description provided for @dispEmpty.
  ///
  /// In en, this message translates to:
  /// **'No text'**
  String get dispEmpty;

  /// No description provided for @dispError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get dispError;

  /// No description provided for @dispInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get dispInfo;

  /// No description provided for @itIsAPayment.
  ///
  /// In en, this message translates to:
  /// **'It\'s a payment'**
  String get itIsAPayment;

  /// No description provided for @madeCard.
  ///
  /// In en, this message translates to:
  /// **'Added to Check payments'**
  String get madeCard;

  /// No description provided for @noAmountInText.
  ///
  /// In en, this message translates to:
  /// **'This text has no RM amount.'**
  String get noAmountInText;

  /// No description provided for @clearLog.
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get clearLog;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @paymentAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment apps'**
  String get paymentAppsTitle;

  /// No description provided for @paymentAppsBody.
  ///
  /// In en, this message translates to:
  /// **'Saku reads notifications only from the apps you tick.'**
  String get paymentAppsBody;

  /// No description provided for @paymentAppsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get paymentAppsSearch;

  /// No description provided for @paymentAppsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No apps found.'**
  String get paymentAppsEmpty;

  /// No description provided for @paymentAppsNone.
  ///
  /// In en, this message translates to:
  /// **'No apps ticked: Saku reads nothing.'**
  String get paymentAppsNone;

  /// No description provided for @paymentAppsSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment apps saved'**
  String get paymentAppsSaved;

  /// No description provided for @troubleshootingTitle.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting'**
  String get troubleshootingTitle;

  /// No description provided for @restartTracking.
  ///
  /// In en, this message translates to:
  /// **'Restart payment tracking'**
  String get restartTracking;

  /// No description provided for @restartTrackingBody.
  ///
  /// In en, this message translates to:
  /// **'Use this when new payments stop showing up in Saku.'**
  String get restartTrackingBody;

  /// No description provided for @reconnectAttempted.
  ///
  /// In en, this message translates to:
  /// **'Trying to reconnect. If an alert appears, tap it.'**
  String get reconnectAttempted;

  /// No description provided for @reconnectNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Notification access is off. Turn it on first.'**
  String get reconnectNoAccess;

  /// No description provided for @reconnectThrottled.
  ///
  /// In en, this message translates to:
  /// **'Saku tried a moment ago. Wait a little and try again.'**
  String get reconnectThrottled;

  /// No description provided for @reconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Saku could not restart tracking.'**
  String get reconnectFailed;

  /// No description provided for @forceStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Don\'t Force stop Saku'**
  String get forceStopTitle;

  /// No description provided for @forceStopBody.
  ///
  /// In en, this message translates to:
  /// **'If you Force stop Saku in Android settings, Android stops payment tracking until you open Saku again. This is an Android rule.'**
  String get forceStopBody;

  /// No description provided for @batteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery: No restrictions'**
  String get batteryTitle;

  /// No description provided for @batteryBody.
  ///
  /// In en, this message translates to:
  /// **'Set Saku\'s battery use to No restrictions, so Android does not stop tracking in the background.'**
  String get batteryBody;

  /// No description provided for @batteryDone.
  ///
  /// In en, this message translates to:
  /// **'Battery use is not restricted.'**
  String get batteryDone;

  /// No description provided for @openBatterySettings.
  ///
  /// In en, this message translates to:
  /// **'Open battery settings'**
  String get openBatterySettings;

  /// No description provided for @xiaomiTitle.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi, Redmi, POCO: Autostart'**
  String get xiaomiTitle;

  /// No description provided for @xiaomiBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on Autostart for Saku, set Battery saver to No restrictions, and lock Saku in Recent apps.'**
  String get xiaomiBody;

  /// No description provided for @openAutostart.
  ///
  /// In en, this message translates to:
  /// **'Open Autostart settings'**
  String get openAutostart;

  /// No description provided for @testNotification.
  ///
  /// In en, this message translates to:
  /// **'Test a notification'**
  String get testNotification;

  /// No description provided for @testNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Paste a sample notification to check the amount and shop.'**
  String get testNotificationBody;

  /// No description provided for @notificationText.
  ///
  /// In en, this message translates to:
  /// **'Notification text'**
  String get notificationText;

  /// No description provided for @testButton.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get testButton;

  /// No description provided for @parserNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No RM amount found: this text would be skipped.'**
  String get parserNoMatch;

  /// No description provided for @parserKnown.
  ///
  /// In en, this message translates to:
  /// **'Exact rule'**
  String get parserKnown;

  /// No description provided for @parserGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generic rule'**
  String get parserGeneric;

  /// No description provided for @notificationAccess.
  ///
  /// In en, this message translates to:
  /// **'Notification access'**
  String get notificationAccess;

  /// No description provided for @accessOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get accessOn;

  /// No description provided for @accessOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get accessOff;

  /// No description provided for @listenerConnected.
  ///
  /// In en, this message translates to:
  /// **'Listener connected'**
  String get listenerConnected;

  /// No description provided for @listenerDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Listener not connected'**
  String get listenerDisconnected;

  /// No description provided for @openAccessSettings.
  ///
  /// In en, this message translates to:
  /// **'Open notification access'**
  String get openAccessSettings;

  /// No description provided for @onbWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Every ringgit, one swipe.'**
  String get onbWelcomeTitle;

  /// No description provided for @onbWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Saku reads your bank and wallet notifications, so you do not type payments. You check each one with one swipe.'**
  String get onbWelcomeBody;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @onbStep.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String onbStep(int n, int total);

  /// No description provided for @onbAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on notification access'**
  String get onbAccessTitle;

  /// No description provided for @onbAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Saku reads notifications only from the payment apps you pick. Nothing counts until you check it.'**
  String get onbAccessBody;

  /// No description provided for @turnOnAccess.
  ///
  /// In en, this message translates to:
  /// **'Turn on access'**
  String get turnOnAccess;

  /// No description provided for @onbBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Android blocked access'**
  String get onbBlockedTitle;

  /// No description provided for @onbBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Android 13 and later block this for apps installed from an APK. Open App info, tap ⋮, then Allow restricted settings. Then turn on access again.'**
  String get onbBlockedBody;

  /// No description provided for @openAppInfo.
  ///
  /// In en, this message translates to:
  /// **'Open App info'**
  String get openAppInfo;

  /// No description provided for @onbAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your payment apps'**
  String get onbAppsTitle;

  /// No description provided for @onbRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep tracking running'**
  String get onbRunningTitle;

  /// No description provided for @onbRunningBody.
  ///
  /// In en, this message translates to:
  /// **'Android may stop apps in the background. These steps keep payment tracking alive.'**
  String get onbRunningBody;

  /// No description provided for @onbReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re set'**
  String get onbReadyTitle;

  /// No description provided for @onbReadyBody.
  ///
  /// In en, this message translates to:
  /// **'New payments wait in Check payments. Swipe right to save, left for Not a payment.'**
  String get onbReadyBody;

  /// No description provided for @finishOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Start using Saku'**
  String get finishOnboarding;

  /// No description provided for @meTitle.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meTitle;

  /// No description provided for @insights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insights;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsMyAccounts.
  ///
  /// In en, this message translates to:
  /// **'My accounts'**
  String get settingsMyAccounts;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories and buckets'**
  String get settingsCategories;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsSync.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get settingsSync;

  /// No description provided for @settingsUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsUpdates;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get settingsPrivacy;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'API {host} · version {version}'**
  String aboutBody(String host, String version);

  /// No description provided for @socialFeed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get socialFeed;

  /// No description provided for @socialFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get socialFriends;

  /// No description provided for @socialGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get socialGroups;

  /// No description provided for @planTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get planTitle;

  /// No description provided for @sharePaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Share payment'**
  String get sharePaymentTitle;

  /// No description provided for @numberPadBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get numberPadBackspace;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
