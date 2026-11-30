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
  /// **'Most people pick this'**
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

  /// No description provided for @bucketNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs'**
  String get bucketNeeds;

  /// No description provided for @bucketWants.
  ///
  /// In en, this message translates to:
  /// **'Wants'**
  String get bucketWants;

  /// No description provided for @bucketSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get bucketSavings;

  /// No description provided for @fieldBucket.
  ///
  /// In en, this message translates to:
  /// **'Bucket'**
  String get fieldBucket;

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// No description provided for @countsAsIncome.
  ///
  /// In en, this message translates to:
  /// **'Counts as income'**
  String get countsAsIncome;

  /// No description provided for @countsAsIncomeHint.
  ///
  /// In en, this message translates to:
  /// **'Money in this category is part of your income.'**
  String get countsAsIncomeHint;

  /// No description provided for @notIncome.
  ///
  /// In en, this message translates to:
  /// **'Not income'**
  String get notIncome;

  /// No description provided for @worksLike.
  ///
  /// In en, this message translates to:
  /// **'Works like…'**
  String get worksLike;

  /// No description provided for @worksLikeValue.
  ///
  /// In en, this message translates to:
  /// **'Works like {name}'**
  String worksLikeValue(String name);

  /// No description provided for @worksLikeNone.
  ///
  /// In en, this message translates to:
  /// **'Personal (no link)'**
  String get worksLikeNone;

  /// No description provided for @worksLikeHint.
  ///
  /// In en, this message translates to:
  /// **'Links it to a default category for crowd and AI suggestions and group tabs. Without it, the category is personal.'**
  String get worksLikeHint;

  /// No description provided for @archivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedLabel;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @defaultCategoryNote.
  ///
  /// In en, this message translates to:
  /// **'Default category: it can be renamed, not deleted.'**
  String get defaultCategoryNote;

  /// No description provided for @bucketAllMonths.
  ///
  /// In en, this message translates to:
  /// **'Moving a category to another bucket changes every month, past ones too.'**
  String get bucketAllMonths;

  /// No description provided for @categoryNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get categoryNameEmpty;

  /// No description provided for @categoryNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use at most {max} characters.'**
  String categoryNameTooLong(int max);

  /// No description provided for @categoryNameTaken.
  ///
  /// In en, this message translates to:
  /// **'You already have a category with this name.'**
  String get categoryNameTaken;

  /// No description provided for @categoryArchived.
  ///
  /// In en, this message translates to:
  /// **'{name} archived'**
  String categoryArchived(String name);

  /// No description provided for @categoryAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String categoryAdded(String name);

  /// No description provided for @myAccountsBody.
  ///
  /// In en, this message translates to:
  /// **'Names your own transfers show, such as your full name as banks print it, or “TNG EWALLET”. Payments to or from these are own transfers.'**
  String get myAccountsBody;

  /// No description provided for @myAccountsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet.'**
  String get myAccountsEmpty;

  /// No description provided for @addMyAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addMyAccount;

  /// No description provided for @myAccountNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name as the bank shows it'**
  String get myAccountNameHint;

  /// No description provided for @myAccountExists.
  ///
  /// In en, this message translates to:
  /// **'That name is already in My accounts.'**
  String get myAccountExists;

  /// No description provided for @myAccountRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {label}'**
  String myAccountRemoved(String label);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @counterpartyKind.
  ///
  /// In en, this message translates to:
  /// **'Shop or person'**
  String get counterpartyKind;

  /// No description provided for @thisIsAShop.
  ///
  /// In en, this message translates to:
  /// **'This is a shop'**
  String get thisIsAShop;

  /// No description provided for @thisIsAPerson.
  ///
  /// In en, this message translates to:
  /// **'This is a person'**
  String get thisIsAPerson;

  /// No description provided for @counterpartyKindHint.
  ///
  /// In en, this message translates to:
  /// **'Only shops are used for crowd and AI suggestions.'**
  String get counterpartyKindHint;

  /// No description provided for @planMonthSoFar.
  ///
  /// In en, this message translates to:
  /// **'{month} so far'**
  String planMonthSoFar(String month);

  /// No description provided for @planIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get planIncome;

  /// No description provided for @planNoIncome.
  ///
  /// In en, this message translates to:
  /// **'No income recorded this month.'**
  String get planNoIncome;

  /// No description provided for @planCategoriseIncome.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Categorise 1 payment to see your full income} other{Categorise {count} payments to see your full income}}'**
  String planCategoriseIncome(int count);

  /// No description provided for @statusOnTrack.
  ///
  /// In en, this message translates to:
  /// **'on track'**
  String get statusOnTrack;

  /// No description provided for @statusClose.
  ///
  /// In en, this message translates to:
  /// **'close to limit'**
  String get statusClose;

  /// No description provided for @statusOverBy.
  ///
  /// In en, this message translates to:
  /// **'over by {amount}'**
  String statusOverBy(String amount);

  /// No description provided for @statusShortBy.
  ///
  /// In en, this message translates to:
  /// **'short by {amount}'**
  String statusShortBy(String amount);

  /// No description provided for @planOfTarget.
  ///
  /// In en, this message translates to:
  /// **'of {target} target'**
  String planOfTarget(String target);

  /// No description provided for @planTargetPct.
  ///
  /// In en, this message translates to:
  /// **'Target {pct}%'**
  String planTargetPct(int pct);

  /// No description provided for @planUsedPct.
  ///
  /// In en, this message translates to:
  /// **'{pct}%'**
  String planUsedPct(int pct);

  /// No description provided for @planNoPercent.
  ///
  /// In en, this message translates to:
  /// **'–'**
  String get planNoPercent;

  /// No description provided for @planUncategorized.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 uncategorized payment} other{{count} uncategorized payments}}'**
  String planUncategorized(int count);

  /// No description provided for @categorise.
  ///
  /// In en, this message translates to:
  /// **'Categorise'**
  String get categorise;

  /// No description provided for @planPace.
  ///
  /// In en, this message translates to:
  /// **'At this pace: {amount} by month end'**
  String planPace(String amount);

  /// No description provided for @planSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get planSpending;

  /// No description provided for @planLeftover.
  ///
  /// In en, this message translates to:
  /// **'Savings (leftover)'**
  String get planLeftover;

  /// No description provided for @planOverByAmount.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String planOverByAmount(String amount);

  /// No description provided for @planMovedToSavings.
  ///
  /// In en, this message translates to:
  /// **'of which {amount} moved to savings'**
  String planMovedToSavings(String amount);

  /// No description provided for @editTargets.
  ///
  /// In en, this message translates to:
  /// **'Edit targets'**
  String get editTargets;

  /// No description provided for @targetsBody.
  ///
  /// In en, this message translates to:
  /// **'Parts of your income, in whole percent.'**
  String get targetsBody;

  /// No description provided for @targetsMustAddUp.
  ///
  /// In en, this message translates to:
  /// **'The three parts must add up to 100%.'**
  String get targetsMustAddUp;

  /// No description provided for @targetsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total {pct}%'**
  String targetsTotal(int pct);

  /// No description provided for @targetsSaved.
  ///
  /// In en, this message translates to:
  /// **'Targets saved'**
  String get targetsSaved;

  /// No description provided for @homePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'This month\'s 50/30/20'**
  String get homePlanTitle;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInIntro.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync your payments and to use friends, groups and AI suggestions. Capture, Check payments and your plan work without an account.'**
  String get signInIntro;

  /// No description provided for @signInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInGoogle;

  /// No description provided for @signInEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInEmailLabel;

  /// No description provided for @signInSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signInSendCode;

  /// No description provided for @signInCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'One-time code'**
  String get signInCodeLabel;

  /// No description provided for @signInCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}.'**
  String signInCodeSent(String email);

  /// No description provided for @signInVerify.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInVerify;

  /// No description provided for @signInOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get signInOr;

  /// No description provided for @signInDevTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in as a seeded user'**
  String get signInDevTitle;

  /// No description provided for @signInDevBody.
  ///
  /// In en, this message translates to:
  /// **'Dev servers only (AUTH_MODE=dev).'**
  String get signInDevBody;

  /// No description provided for @signInDevEmpty.
  ///
  /// In en, this message translates to:
  /// **'No seeded users on this server.'**
  String get signInDevEmpty;

  /// No description provided for @signInClerkMissing.
  ///
  /// In en, this message translates to:
  /// **'Google and email sign-in are not set up in this build.'**
  String get signInClerkMissing;

  /// No description provided for @signInErrorCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get signInErrorCode;

  /// No description provided for @signInErrorFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in didn\'t work. Try again.'**
  String get signInErrorFailed;

  /// No description provided for @signInCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was closed.'**
  String get signInCancelled;

  /// No description provided for @signInExpired.
  ///
  /// In en, this message translates to:
  /// **'You were signed out. Sign in again to keep syncing.'**
  String get signInExpired;

  /// No description provided for @signedInDone.
  ///
  /// In en, this message translates to:
  /// **'You\'re signed in.'**
  String get signedInDone;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorGeneric;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'The server didn\'t accept this.'**
  String get errorValidation;

  /// No description provided for @errorWrongEnvironment.
  ///
  /// In en, this message translates to:
  /// **'This build points at the wrong server.'**
  String get errorWrongEnvironment;

  /// No description provided for @errorUsernameTooSoon.
  ///
  /// In en, this message translates to:
  /// **'You can change your username once every 30 days.'**
  String get errorUsernameTooSoon;

  /// No description provided for @diffAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this phone\'s data first?'**
  String get diffAccountTitle;

  /// No description provided for @diffAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This phone has payments and settings from another account. Remove them, or keep them and merge them into this account.'**
  String get diffAccountBody;

  /// No description provided for @diffAccountRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get diffAccountRemove;

  /// No description provided for @diffAccountKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep and merge'**
  String get diffAccountKeep;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'What Saku uploads'**
  String get consentTitle;

  /// No description provided for @consentIntro.
  ///
  /// In en, this message translates to:
  /// **'To sync, Saku uploads these to your account:'**
  String get consentIntro;

  /// No description provided for @consentPayments.
  ///
  /// In en, this message translates to:
  /// **'Saved payments, including the bank notification text'**
  String get consentPayments;

  /// No description provided for @consentCategories.
  ///
  /// In en, this message translates to:
  /// **'Your categories and buckets'**
  String get consentCategories;

  /// No description provided for @consentSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings: your 50/30/20 targets, My accounts and shop or person choices'**
  String get consentSettings;

  /// No description provided for @consentStays.
  ///
  /// In en, this message translates to:
  /// **'Waiting payments, the notification log and dropped notifications stay on this phone.'**
  String get consentStays;

  /// No description provided for @consentPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Only you can see the notification text. You can delete your account at any time in Settings.'**
  String get consentPrivacy;

  /// No description provided for @consentAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get consentAgree;

  /// No description provided for @consentDecline.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get consentDecline;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a username'**
  String get profileTitle;

  /// No description provided for @profileUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get profileUsernameLabel;

  /// No description provided for @profileUsernameHelp.
  ///
  /// In en, this message translates to:
  /// **'3–20 of a–z, 0–9, _ and ., starting with a letter.'**
  String get profileUsernameHelp;

  /// No description provided for @usernameAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get usernameAvailable;

  /// No description provided for @usernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is taken.'**
  String get usernameTaken;

  /// No description provided for @usernameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3–20 of a–z, 0–9, _ and ., starting with a letter.'**
  String get usernameInvalid;

  /// No description provided for @usernameChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get usernameChecking;

  /// No description provided for @profileDisplayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileDisplayNameLabel;

  /// No description provided for @profileDisplayNameHelp.
  ///
  /// In en, this message translates to:
  /// **'Friends and group members see your display name and username.'**
  String get profileDisplayNameHelp;

  /// No description provided for @displayNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 1–40 characters.'**
  String get displayNameInvalid;

  /// No description provided for @profileContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get profileContinue;

  /// No description provided for @accountSignedOut.
  ///
  /// In en, this message translates to:
  /// **'You\'re not signed in. Everything on this phone works without an account.'**
  String get accountSignedOut;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accountSignIn;

  /// No description provided for @accountUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get accountUsername;

  /// No description provided for @accountDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get accountDisplayName;

  /// No description provided for @accountEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountEmail;

  /// No description provided for @accountChangeUsername.
  ///
  /// In en, this message translates to:
  /// **'Change username'**
  String get accountChangeUsername;

  /// No description provided for @accountUsernameNextChange.
  ///
  /// In en, this message translates to:
  /// **'You can change it again on {date}.'**
  String accountUsernameNextChange(String date);

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your payments stay on this phone. Sync stops until you sign in again.'**
  String get accountSignOutBody;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Within 24 hours the server deletes your profile, synced payments, categories, posts, friends, groups and insights. Payments on this phone stay. Type your username to confirm.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleteStarted.
  ///
  /// In en, this message translates to:
  /// **'Your account is being deleted.'**
  String get accountDeleteStarted;

  /// No description provided for @accountSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get accountSaved;

  /// No description provided for @syncSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync this phone.'**
  String get syncSignedOut;

  /// No description provided for @syncLastPush.
  ///
  /// In en, this message translates to:
  /// **'Last upload'**
  String get syncLastPush;

  /// No description provided for @syncLastPull.
  ///
  /// In en, this message translates to:
  /// **'Last download'**
  String get syncLastPull;

  /// No description provided for @syncLastSuccess.
  ///
  /// In en, this message translates to:
  /// **'Last successful sync'**
  String get syncLastSuccess;

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get syncNever;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to upload'**
  String get syncPending;

  /// No description provided for @syncIssues.
  ///
  /// In en, this message translates to:
  /// **'Sync issues'**
  String get syncIssues;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncRunning;

  /// No description provided for @syncUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncUpToDate;

  /// No description provided for @syncRetryAt.
  ///
  /// In en, this message translates to:
  /// **'No connection. Trying again at {time}.'**
  String syncRetryAt(String time);

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync stopped ({code}).'**
  String syncFailed(String code);

  /// No description provided for @syncIssuesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sync issues.'**
  String get syncIssuesEmpty;

  /// No description provided for @syncIssueRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get syncIssueRetry;

  /// No description provided for @syncIssueDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get syncIssueDiscard;

  /// No description provided for @syncIssueDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'This change will not be uploaded. The phone keeps its copy. Discard it?'**
  String get syncIssueDiscardBody;

  /// No description provided for @syncEntityPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get syncEntityPayment;

  /// No description provided for @syncEntityCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get syncEntityCategory;

  /// No description provided for @syncEntityPlanTargets.
  ///
  /// In en, this message translates to:
  /// **'50/30/20 targets'**
  String get syncEntityPlanTargets;

  /// No description provided for @syncEntityMyAccount.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get syncEntityMyAccount;

  /// No description provided for @syncEntityOverride.
  ///
  /// In en, this message translates to:
  /// **'Shop or person setting'**
  String get syncEntityOverride;

  /// No description provided for @syncErrorValidation.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this change.'**
  String get syncErrorValidation;

  /// No description provided for @syncErrorIdConflict.
  ///
  /// In en, this message translates to:
  /// **'This record belongs to another account.'**
  String get syncErrorIdConflict;

  /// No description provided for @syncErrorOther.
  ///
  /// In en, this message translates to:
  /// **'Error {code}'**
  String syncErrorOther(String code);

  /// No description provided for @updateRequiredBanner.
  ///
  /// In en, this message translates to:
  /// **'Update the app to keep syncing'**
  String get updateRequiredBanner;

  /// No description provided for @clockSkewBanner.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s clock is off'**
  String get clockSkewBanner;

  /// No description provided for @aboutLastSync.
  ///
  /// In en, this message translates to:
  /// **'Last successful sync: {when}'**
  String aboutLastSync(String when);

  /// No description provided for @aboutAppVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({code})'**
  String aboutAppVersion(String version, String code);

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
