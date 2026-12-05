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
  /// **'BoLui'**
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
  /// **'This part of BoLui is still being built.'**
  String get placeholderBody;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'BoLui could not load your data. Close BoLui and open it again.'**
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
  /// **'Turn on notification access so BoLui can read payments.'**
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
  /// **'Uncategorised'**
  String get uncategorized;

  /// No description provided for @unknownShop.
  ///
  /// In en, this message translates to:
  /// **'Unknown shop'**
  String get unknownShop;

  /// No description provided for @homeSpentThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Spent this month'**
  String get homeSpentThisMonth;

  /// No description provided for @homeSpentWeek.
  ///
  /// In en, this message translates to:
  /// **'Spent in the last 7 days'**
  String get homeSpentWeek;

  /// No description provided for @homeSpent3Months.
  ///
  /// In en, this message translates to:
  /// **'Spent in the last 3 months'**
  String get homeSpent3Months;

  /// No description provided for @homeSpentYear.
  ///
  /// In en, this message translates to:
  /// **'Spent in the last 12 months'**
  String get homeSpentYear;

  /// No description provided for @homeSpentAll.
  ///
  /// In en, this message translates to:
  /// **'Spent since your first payment'**
  String get homeSpentAll;

  /// No description provided for @homeSpentBy.
  ///
  /// In en, this message translates to:
  /// **'Spent by {date}'**
  String homeSpentBy(String date);

  /// No description provided for @homeDeltaMore.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than {period}'**
  String homeDeltaMore(String amount, String period);

  /// No description provided for @homeDeltaLess.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than {period}'**
  String homeDeltaLess(String amount, String period);

  /// No description provided for @homeDeltaSame.
  ///
  /// In en, this message translates to:
  /// **'Same as {period}'**
  String homeDeltaSame(String period);

  /// No description provided for @homeVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'this time last month'**
  String get homeVsLastMonth;

  /// No description provided for @homeVsWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'the 7 days before'**
  String get homeVsWeekBefore;

  /// No description provided for @homeVs3MonthsBefore.
  ///
  /// In en, this message translates to:
  /// **'the 3 months before'**
  String get homeVs3MonthsBefore;

  /// No description provided for @homeVsYearBefore.
  ///
  /// In en, this message translates to:
  /// **'the 12 months before'**
  String get homeVsYearBefore;

  /// No description provided for @homePeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'1W'**
  String get homePeriodWeek;

  /// No description provided for @homePeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'1M'**
  String get homePeriodMonth;

  /// No description provided for @homePeriod3Months.
  ///
  /// In en, this message translates to:
  /// **'3M'**
  String get homePeriod3Months;

  /// No description provided for @homePeriodYear.
  ///
  /// In en, this message translates to:
  /// **'1Y'**
  String get homePeriodYear;

  /// No description provided for @homePeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homePeriodAll;

  /// No description provided for @homeHideChart.
  ///
  /// In en, this message translates to:
  /// **'Hide chart'**
  String get homeHideChart;

  /// No description provided for @homeShowChart.
  ///
  /// In en, this message translates to:
  /// **'Show chart'**
  String get homeShowChart;

  /// No description provided for @homeWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe to save or skip each one'**
  String get homeWaitingBody;

  /// No description provided for @homeCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get homeCheck;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your spending shows up here'**
  String get homeEmptyTitle;

  /// No description provided for @homeInsightTitle.
  ///
  /// In en, this message translates to:
  /// **'Your {month} summary is ready'**
  String homeInsightTitle(String month);

  /// No description provided for @homeInsightBody.
  ///
  /// In en, this message translates to:
  /// **'See where your money went and what changed.'**
  String get homeInsightBody;

  /// No description provided for @homeInsightAction.
  ///
  /// In en, this message translates to:
  /// **'Read summary'**
  String get homeInsightAction;

  /// No description provided for @checkPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Check payments'**
  String get checkPaymentsTitle;

  /// No description provided for @checkLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String checkLeft(int count);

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
  /// **'You\'re all caught up'**
  String get allCaughtUp;

  /// No description provided for @allCaughtUpBody.
  ///
  /// In en, this message translates to:
  /// **'New payments show up here as soon as BoLui reads them.'**
  String get allCaughtUpBody;

  /// No description provided for @checkSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to save, left if it is not a payment'**
  String get checkSwipeHint;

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

  /// No description provided for @aiSuggests.
  ///
  /// In en, this message translates to:
  /// **'Suggested by AI'**
  String get aiSuggests;

  /// No description provided for @aiReadAmount.
  ///
  /// In en, this message translates to:
  /// **'AI read {amount}'**
  String aiReadAmount(String amount);

  /// No description provided for @aiMightNotBePayment.
  ///
  /// In en, this message translates to:
  /// **'Might not be a payment'**
  String get aiMightNotBePayment;

  /// No description provided for @unchecked.
  ///
  /// In en, this message translates to:
  /// **'Unchecked'**
  String get unchecked;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More…'**
  String get more;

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

  /// No description provided for @fieldFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fieldFrom;

  /// No description provided for @fieldPaidTo.
  ///
  /// In en, this message translates to:
  /// **'Paid to'**
  String get fieldPaidTo;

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

  /// No description provided for @activityToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get activityToday;

  /// No description provided for @activityYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get activityYesterday;

  /// No description provided for @activityPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get activityPreviousMonth;

  /// No description provided for @activityNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get activityNextMonth;

  /// No description provided for @activityClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get activityClearSearch;

  /// No description provided for @activityEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No payments yet'**
  String get activityEmptyTitle;

  /// No description provided for @activityLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get activityLoadFailedTitle;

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

  /// No description provided for @paymentOptionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get paymentOptionsHeader;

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

  /// No description provided for @addPaymentToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String addPaymentToday(String time);

  /// No description provided for @addPaymentByHand.
  ///
  /// In en, this message translates to:
  /// **'Added by hand'**
  String get addPaymentByHand;

  /// No description provided for @addPaymentDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this payment?'**
  String get addPaymentDiscardTitle;

  /// No description provided for @addPaymentDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'The amount and details you typed are not saved.'**
  String get addPaymentDiscardBody;

  /// No description provided for @addPaymentDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get addPaymentDiscard;

  /// No description provided for @addPaymentKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get addPaymentKeepEditing;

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

  /// No description provided for @logEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet'**
  String get logEmptyTitle;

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
  /// **'App not turned on'**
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

  /// No description provided for @dispNotPayment.
  ///
  /// In en, this message translates to:
  /// **'Not a payment'**
  String get dispNotPayment;

  /// No description provided for @dispInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get dispInfo;

  /// No description provided for @dispSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as a payment'**
  String get dispSaved;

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
  /// **'BoLui reads notifications only from the apps you turn on.'**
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
  /// **'No apps turned on: BoLui reads nothing.'**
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

  /// No description provided for @tsTrackingSection.
  ///
  /// In en, this message translates to:
  /// **'Payment tracking'**
  String get tsTrackingSection;

  /// No description provided for @tsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tsOpen;

  /// No description provided for @restartTracking.
  ///
  /// In en, this message translates to:
  /// **'Restart payment tracking'**
  String get restartTracking;

  /// No description provided for @restartTrackingBody.
  ///
  /// In en, this message translates to:
  /// **'Use this when new payments stop showing up in BoLui.'**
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
  /// **'BoLui tried a moment ago. Wait a little and try again.'**
  String get reconnectThrottled;

  /// No description provided for @reconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'BoLui could not restart tracking.'**
  String get reconnectFailed;

  /// No description provided for @forceStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Don\'t Force stop BoLui'**
  String get forceStopTitle;

  /// No description provided for @forceStopBody.
  ///
  /// In en, this message translates to:
  /// **'If you Force stop BoLui in Android settings, Android stops payment tracking until you open BoLui again. This is an Android rule.'**
  String get forceStopBody;

  /// No description provided for @batteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery: No restrictions'**
  String get batteryTitle;

  /// No description provided for @batteryBody.
  ///
  /// In en, this message translates to:
  /// **'Set BoLui\'s battery use to No restrictions, so Android does not stop tracking in the background.'**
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
  /// **'Turn on Autostart for BoLui, set Battery saver to No restrictions, and lock BoLui in Recent apps.'**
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
  /// **'BoLui reads your bank and wallet notifications, so you do not type payments. You check each one with one swipe.'**
  String get onbWelcomeBody;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @onbSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up BoLui'**
  String get onbSetupTitle;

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
  /// **'BoLui reads notifications only from the payment apps you pick. Nothing counts until you check it.'**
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

  /// No description provided for @onbPickApps.
  ///
  /// In en, this message translates to:
  /// **'Pick payment apps'**
  String get onbPickApps;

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
  /// **'Start using BoLui'**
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

  /// No description provided for @settingsPaymentsSection.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get settingsPaymentsSection;

  /// No description provided for @settingsAccountSection.
  ///
  /// In en, this message translates to:
  /// **'Account and privacy'**
  String get settingsAccountSection;

  /// No description provided for @settingsAboutApp.
  ///
  /// In en, this message translates to:
  /// **'About BoLui'**
  String get settingsAboutApp;

  /// No description provided for @settingsLicences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get settingsLicences;

  /// No description provided for @settingsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get settingsOpen;

  /// No description provided for @meSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get meSignedOut;

  /// No description provided for @meSignedOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your payments stay on this phone.'**
  String get meSignedOutBody;

  /// No description provided for @meInsightsBody.
  ///
  /// In en, this message translates to:
  /// **'Your monthly summaries'**
  String get meInsightsBody;

  /// No description provided for @meSettingsBody.
  ///
  /// In en, this message translates to:
  /// **'Payments, account and notifications'**
  String get meSettingsBody;

  /// No description provided for @meYourMoney.
  ///
  /// In en, this message translates to:
  /// **'Your money'**
  String get meYourMoney;

  /// No description provided for @meFriendsBody.
  ///
  /// In en, this message translates to:
  /// **'People who see the payments you share'**
  String get meFriendsBody;

  /// No description provided for @meGroupsBody.
  ///
  /// In en, this message translates to:
  /// **'Group leaderboards and posts'**
  String get meGroupsBody;

  /// No description provided for @meAppSection.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get meAppSection;

  /// No description provided for @meStatPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments this month'**
  String get meStatPayments;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// No description provided for @aboutServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get aboutServer;

  /// No description provided for @developerOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer options'**
  String get developerOptionsTitle;

  /// No description provided for @developerOptionsOn.
  ///
  /// In en, this message translates to:
  /// **'Developer options on'**
  String get developerOptionsOn;

  /// No description provided for @developerOptionsAlreadyOn.
  ///
  /// In en, this message translates to:
  /// **'Developer options are already on'**
  String get developerOptionsAlreadyOn;

  /// No description provided for @developerOptionsUse.
  ///
  /// In en, this message translates to:
  /// **'Use developer options'**
  String get developerOptionsUse;

  /// No description provided for @developerDesignSystem.
  ///
  /// In en, this message translates to:
  /// **'Design system'**
  String get developerDesignSystem;

  /// No description provided for @developerToolsSection.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get developerToolsSection;

  /// No description provided for @designSystemDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get designSystemDarkMode;

  /// No description provided for @uiBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get uiBack;

  /// No description provided for @uiDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get uiDismiss;

  /// No description provided for @uiResendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get uiResendCode;

  /// No description provided for @uiResendCodeIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String uiResendCodeIn(int seconds);

  /// No description provided for @uiApproxMinutes.
  ///
  /// In en, this message translates to:
  /// **'Approx. {minutes} min'**
  String uiApproxMinutes(int minutes);

  /// No description provided for @uiStepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get uiStepDone;

  /// No description provided for @uiStepCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current step'**
  String get uiStepCurrent;

  /// No description provided for @uiStepTodo.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get uiStepTodo;

  /// No description provided for @insightsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No monthly summaries yet. BoLui writes one on the 1st of each month for the month before.'**
  String get insightsEmpty;

  /// No description provided for @insightsSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to get a monthly summary of your payments.'**
  String get insightsSignedOut;

  /// No description provided for @insightsSummaryByAi.
  ///
  /// In en, this message translates to:
  /// **'Summary written by AI from the facts below.'**
  String get insightsSummaryByAi;

  /// No description provided for @insightsSummaryByTemplate.
  ///
  /// In en, this message translates to:
  /// **'Summary built from the facts below.'**
  String get insightsSummaryByTemplate;

  /// No description provided for @insightsChangedNotice.
  ///
  /// In en, this message translates to:
  /// **'Written before later changes'**
  String get insightsChangedNotice;

  /// No description provided for @insightsChangedBody.
  ///
  /// In en, this message translates to:
  /// **'You changed payments of this month after the summary was written. The facts below are up to date.'**
  String get insightsChangedBody;

  /// No description provided for @insightsFacts.
  ///
  /// In en, this message translates to:
  /// **'Facts'**
  String get insightsFacts;

  /// No description provided for @insightsNoFacts.
  ///
  /// In en, this message translates to:
  /// **'No facts for this month.'**
  String get insightsNoFacts;

  /// No description provided for @insightsNotFound.
  ///
  /// In en, this message translates to:
  /// **'There is no summary for this month.'**
  String get insightsNotFound;

  /// No description provided for @insightsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your summaries. Pull down to try again.'**
  String get insightsLoadFailed;

  /// No description provided for @insightsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Show older months'**
  String get insightsLoadMore;

  /// No description provided for @insightsSignedOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly summaries'**
  String get insightsSignedOutTitle;

  /// No description provided for @insightsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No summaries yet'**
  String get insightsEmptyTitle;

  /// No description provided for @insightsErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get insightsErrorTitle;

  /// No description provided for @insightsRecurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring bills'**
  String get insightsRecurringTitle;

  /// No description provided for @insightsGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get insightsGroupsTitle;

  /// No description provided for @notifIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose which notifications BoLui shows on this phone. They arrive when BoLui syncs: right away while it is open, otherwise within about 15 minutes.'**
  String get notifIntro;

  /// No description provided for @notifFriendRequestReceived.
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get notifFriendRequestReceived;

  /// No description provided for @notifFriendRequestReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Someone wants to be friends'**
  String get notifFriendRequestReceivedHint;

  /// No description provided for @notifFriendRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted friend requests'**
  String get notifFriendRequestAccepted;

  /// No description provided for @notifFriendRequestAcceptedHint.
  ///
  /// In en, this message translates to:
  /// **'Someone accepted your friend request'**
  String get notifFriendRequestAcceptedHint;

  /// No description provided for @notifJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get notifJoinRequest;

  /// No description provided for @notifJoinRequestHint.
  ///
  /// In en, this message translates to:
  /// **'Someone asked to join a group you own'**
  String get notifJoinRequestHint;

  /// No description provided for @notifJoinApproved.
  ///
  /// In en, this message translates to:
  /// **'Join approvals'**
  String get notifJoinApproved;

  /// No description provided for @notifJoinApprovedHint.
  ///
  /// In en, this message translates to:
  /// **'You joined a group'**
  String get notifJoinApprovedHint;

  /// No description provided for @notifNewPost.
  ///
  /// In en, this message translates to:
  /// **'New posts'**
  String get notifNewPost;

  /// No description provided for @notifNewPostHint.
  ///
  /// In en, this message translates to:
  /// **'A friend or group member shared a payment'**
  String get notifNewPostHint;

  /// No description provided for @notifReaction.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get notifReaction;

  /// No description provided for @notifReactionHint.
  ///
  /// In en, this message translates to:
  /// **'People reacted to your post (at most one every 10 minutes per post)'**
  String get notifReactionHint;

  /// No description provided for @notifInsightReady.
  ///
  /// In en, this message translates to:
  /// **'Monthly summary'**
  String get notifInsightReady;

  /// No description provided for @notifInsightReadyHint.
  ///
  /// In en, this message translates to:
  /// **'Your summary of last month is ready'**
  String get notifInsightReadyHint;

  /// No description provided for @notifSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the change. Try again.'**
  String get notifSaveFailed;

  /// No description provided for @notifLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your notification settings.'**
  String get notifLoadFailed;

  /// No description provided for @notifSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to choose notifications.'**
  String get notifSignedOut;

  /// No description provided for @notifTrackingNote.
  ///
  /// In en, this message translates to:
  /// **'\"Payment tracking stopped\" alerts come from this phone and are always on.'**
  String get notifTrackingNote;

  /// No description provided for @notifChannelSocial.
  ///
  /// In en, this message translates to:
  /// **'Friends and groups'**
  String get notifChannelSocial;

  /// No description provided for @notifTitleFriendRequestReceived.
  ///
  /// In en, this message translates to:
  /// **'New friend request'**
  String get notifTitleFriendRequestReceived;

  /// No description provided for @notifTitleFriendRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Friend request accepted'**
  String get notifTitleFriendRequestAccepted;

  /// No description provided for @notifTitleJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Request to join your group'**
  String get notifTitleJoinRequest;

  /// No description provided for @notifTitleJoinApproved.
  ///
  /// In en, this message translates to:
  /// **'You joined a group'**
  String get notifTitleJoinApproved;

  /// No description provided for @notifTitleNewPost.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get notifTitleNewPost;

  /// No description provided for @notifTitleReaction.
  ///
  /// In en, this message translates to:
  /// **'New reaction'**
  String get notifTitleReaction;

  /// No description provided for @notifTitleInsightReady.
  ///
  /// In en, this message translates to:
  /// **'Monthly summary ready'**
  String get notifTitleInsightReady;

  /// No description provided for @notifBodyFriendRequestReceived.
  ///
  /// In en, this message translates to:
  /// **'Someone wants to be friends'**
  String get notifBodyFriendRequestReceived;

  /// No description provided for @notifBodyFriendRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Someone accepted your friend request'**
  String get notifBodyFriendRequestAccepted;

  /// No description provided for @notifBodyJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Someone asked to join a group you own'**
  String get notifBodyJoinRequest;

  /// No description provided for @notifBodyJoinApproved.
  ///
  /// In en, this message translates to:
  /// **'Your request to join a group was approved'**
  String get notifBodyJoinApproved;

  /// No description provided for @notifBodyNewPost.
  ///
  /// In en, this message translates to:
  /// **'A friend shared a payment'**
  String get notifBodyNewPost;

  /// No description provided for @notifBodyReaction.
  ///
  /// In en, this message translates to:
  /// **'Someone reacted to your post'**
  String get notifBodyReaction;

  /// No description provided for @notifBodyInsightReady.
  ///
  /// In en, this message translates to:
  /// **'Your summary of last month is ready'**
  String get notifBodyInsightReady;

  /// No description provided for @updateInstalled.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({code})'**
  String updateInstalled(String version, String code);

  /// No description provided for @updateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckNow;

  /// No description provided for @updateStatusUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get updateStatusUpToDate;

  /// No description provided for @updateStatusNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get updateStatusNotChecked;

  /// No description provided for @updateStatusNoSource.
  ///
  /// In en, this message translates to:
  /// **'No update source'**
  String get updateStatusNoSource;

  /// No description provided for @updateStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t finish'**
  String get updateStatusFailed;

  /// No description provided for @updateLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked'**
  String get updateLastChecked;

  /// No description provided for @updateNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get updateNever;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'BoLui is up to date.'**
  String get updateUpToDate;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'BoLui {version} is ready to install.'**
  String updateAvailableBody(String version);

  /// No description provided for @updateWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateWhatsNew;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download and install'**
  String get updateDownload;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update…'**
  String get updateDownloading;

  /// No description provided for @updateDownloadingPct.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update… {pct}%'**
  String updateDownloadingPct(int pct);

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing… Confirm on the Android screen.'**
  String get updateInstalling;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get updateTryAgain;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates. Try again later.'**
  String get updateCheckFailed;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed. Try again later.'**
  String get updateInstallFailed;

  /// No description provided for @updateChecksumFailed.
  ///
  /// In en, this message translates to:
  /// **'The download is damaged (SHA-256 does not match). Nothing was installed.'**
  String get updateChecksumFailed;

  /// No description provided for @updateWrongApk.
  ///
  /// In en, this message translates to:
  /// **'The file is not this BoLui app or not the offered version. Nothing was installed.'**
  String get updateWrongApk;

  /// No description provided for @updateAllowInstall.
  ///
  /// In en, this message translates to:
  /// **'Allow BoLui to install apps on the Android screen, then tap Download again.'**
  String get updateAllowInstall;

  /// No description provided for @updateNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This build doesn\'t look for updates. Install new builds from your computer.'**
  String get updateNotConfigured;

  /// No description provided for @updateBanner.
  ///
  /// In en, this message translates to:
  /// **'Update available: BoLui {version}'**
  String updateBanner(String version);

  /// No description provided for @updateRequiredNote.
  ///
  /// In en, this message translates to:
  /// **'The server needs a newer BoLui to keep syncing. Install the update below.'**
  String get updateRequiredNote;

  /// No description provided for @privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'BoLui follows Malaysia\'s Personal Data Protection Act 2010 (PDPA). This notice says what BoLui keeps, where it is kept and who can see it.'**
  String get privacyIntro;

  /// No description provided for @privacyUploadedTitle.
  ///
  /// In en, this message translates to:
  /// **'What is uploaded'**
  String get privacyUploadedTitle;

  /// No description provided for @privacyUploadedIntro.
  ///
  /// In en, this message translates to:
  /// **'Only when you sign in and tap I agree, BoLui uploads these to your account:'**
  String get privacyUploadedIntro;

  /// No description provided for @privacyUploadedSocial.
  ///
  /// In en, this message translates to:
  /// **'Your username and display name, friends, groups, and the posts you share (payment snapshot, caption, photo)'**
  String get privacyUploadedSocial;

  /// No description provided for @privacyStaysTitle.
  ///
  /// In en, this message translates to:
  /// **'What stays on this phone'**
  String get privacyStaysTitle;

  /// No description provided for @privacyWhoTitle.
  ///
  /// In en, this message translates to:
  /// **'Who sees what'**
  String get privacyWhoTitle;

  /// No description provided for @privacyWhoBody.
  ///
  /// In en, this message translates to:
  /// **'Only you see the bank notification text. It is never in a post, notification, insight, crowd vote, log or analytics event; the AI reading below only reads it. Other people see only your display name, username, the posts you share with them, reactions on those posts and group leaderboard totals.'**
  String get privacyWhoBody;

  /// No description provided for @privacyAiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get privacyAiTitle;

  /// No description provided for @privacyAiBody.
  ///
  /// In en, this message translates to:
  /// **'When you are signed in, each new payment notification\'s text is sent to BoLui\'s server and to Anthropic (Claude) to read the amount, the other side and a category. Your own names (My accounts and your profile name) are replaced with [ME] on this phone first. BoLui\'s server does not store or log the text. Signed out, nothing is sent. Monthly summaries send only the facts list (formatted numbers, category and shop names): never single payments, notification text, people\'s names, or your name or id.'**
  String get privacyAiBody;

  /// No description provided for @privacySecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get privacySecurityTitle;

  /// No description provided for @privacySecurityBody.
  ///
  /// In en, this message translates to:
  /// **'Data is encrypted on the way (TLS 1.2 or newer) and on the server. Photos are private and shown through links that expire.'**
  String get privacySecurityBody;

  /// No description provided for @privacyConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Your consent'**
  String get privacyConsentTitle;

  /// No description provided for @privacyConsentBody.
  ///
  /// In en, this message translates to:
  /// **'BoLui asks for I agree before the first sync. Without it nothing is uploaded and online features stay off.'**
  String get privacyConsentBody;

  /// No description provided for @privacyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your data'**
  String get privacyDeleteTitle;

  /// No description provided for @privacyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Settings, Account, Delete account removes your profile, synced payments, categories, posts, friends, groups and insights from the server within 24 hours. Payments on this phone stay.'**
  String get privacyDeleteBody;

  /// No description provided for @privacyOpenAccount.
  ///
  /// In en, this message translates to:
  /// **'Open Account'**
  String get privacyOpenAccount;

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

  /// No description provided for @shareSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Friends see the amount, shop, category and date. Never the bank message.'**
  String get shareSheetBody;

  /// No description provided for @socialSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Friends, groups and posts'**
  String get socialSignInTitle;

  /// No description provided for @socialSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to add friends, join groups, see the leaderboard and share payments. Your payments stay on this phone until you sign in.'**
  String get socialSignInBody;

  /// No description provided for @socialSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get socialSignInButton;

  /// No description provided for @socialRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get socialRetry;

  /// No description provided for @socialAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get socialAccept;

  /// No description provided for @socialDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get socialDecline;

  /// No description provided for @socialCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get socialCreate;

  /// No description provided for @socialMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get socialMore;

  /// No description provided for @errOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again when you are online.'**
  String get errOffline;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'The server is having trouble. Try again in a moment.'**
  String get errServer;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong ({code}).'**
  String errGeneric(String code);

  /// No description provided for @errValidation.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this. Check what you typed.'**
  String get errValidation;

  /// No description provided for @errRequestExists.
  ///
  /// In en, this message translates to:
  /// **'A request is already waiting.'**
  String get errRequestExists;

  /// No description provided for @errRequestExistsRetry.
  ///
  /// In en, this message translates to:
  /// **'You can ask again from {date}.'**
  String errRequestExistsRetry(String date);

  /// No description provided for @errAlreadyFriends.
  ///
  /// In en, this message translates to:
  /// **'You are already friends.'**
  String get errAlreadyFriends;

  /// No description provided for @errFriendLimitYou.
  ///
  /// In en, this message translates to:
  /// **'You have 500 friends, the most allowed. Remove one first.'**
  String get errFriendLimitYou;

  /// No description provided for @errFriendLimitThem.
  ///
  /// In en, this message translates to:
  /// **'They have 500 friends, the most allowed.'**
  String get errFriendLimitThem;

  /// No description provided for @errBlocked.
  ///
  /// In en, this message translates to:
  /// **'You blocked this person. Unblock them first.'**
  String get errBlocked;

  /// No description provided for @errFriendNotFound.
  ///
  /// In en, this message translates to:
  /// **'No one found with that username or code.'**
  String get errFriendNotFound;

  /// No description provided for @errRequestGone.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer there.'**
  String get errRequestGone;

  /// No description provided for @errRequestExpired.
  ///
  /// In en, this message translates to:
  /// **'This request has expired.'**
  String get errRequestExpired;

  /// No description provided for @errGroupFull.
  ///
  /// In en, this message translates to:
  /// **'This group is full (10 members).'**
  String get errGroupFull;

  /// No description provided for @errGroupLimitYou.
  ///
  /// In en, this message translates to:
  /// **'You are already in 5 groups, the most allowed. Leave one first.'**
  String get errGroupLimitYou;

  /// No description provided for @errGroupLimitThem.
  ///
  /// In en, this message translates to:
  /// **'They are already in 5 groups, the most allowed.'**
  String get errGroupLimitThem;

  /// No description provided for @errAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'Already a member of this group.'**
  String get errAlreadyMember;

  /// No description provided for @errJoinRequestExists.
  ///
  /// In en, this message translates to:
  /// **'You already asked to join this group.'**
  String get errJoinRequestExists;

  /// No description provided for @errGroupCodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No group has this code. The owner may have made a new one.'**
  String get errGroupCodeNotFound;

  /// No description provided for @errOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the group owner can do this.'**
  String get errOwnerOnly;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'You can\'t do this.'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'This is no longer there.'**
  String get errNotFound;

  /// No description provided for @errPostGone.
  ///
  /// In en, this message translates to:
  /// **'This post was deleted, or you can\'t see it.'**
  String get errPostGone;

  /// No description provided for @errPaymentNotSynced.
  ///
  /// In en, this message translates to:
  /// **'This payment has not reached the server yet. Try again in a moment.'**
  String get errPaymentNotSynced;

  /// No description provided for @errPhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The photo is over 5 MB. Pick a smaller one.'**
  String get errPhotoTooLarge;

  /// No description provided for @errUsernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick a username in Settings → Account first.'**
  String get errUsernameRequired;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get errRateLimited;

  /// No description provided for @scanCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'BoLui needs the camera to scan a QR code. Allow it in Android Settings.'**
  String get scanCameraDenied;

  /// No description provided for @scanFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera could not start.'**
  String get scanFailed;

  /// No description provided for @friendsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get friendsAdd;

  /// No description provided for @friendsAddDesc.
  ///
  /// In en, this message translates to:
  /// **'By username or friend code'**
  String get friendsAddDesc;

  /// No description provided for @friendsAddBody.
  ///
  /// In en, this message translates to:
  /// **'Search for their exact username, or type the friend code under their QR.'**
  String get friendsAddBody;

  /// No description provided for @friendsUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get friendsUsernameLabel;

  /// No description provided for @friendsAddShort.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get friendsAddShort;

  /// No description provided for @friendsMyQr.
  ///
  /// In en, this message translates to:
  /// **'My QR'**
  String get friendsMyQr;

  /// No description provided for @friendsMyQrDesc.
  ///
  /// In en, this message translates to:
  /// **'Let friends add you'**
  String get friendsMyQrDesc;

  /// No description provided for @friendsMyQrHint.
  ///
  /// In en, this message translates to:
  /// **'Friends scan this with BoLui to send you a friend request. It holds your friend code, never your email.'**
  String get friendsMyQrHint;

  /// No description provided for @friendsScan.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get friendsScan;

  /// No description provided for @friendsScanDesc.
  ///
  /// In en, this message translates to:
  /// **'Add someone next to you'**
  String get friendsScanDesc;

  /// No description provided for @friendsScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a friend\'s QR'**
  String get friendsScanTitle;

  /// No description provided for @friendsScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR in your friend\'s BoLui (Friends → My QR).'**
  String get friendsScanHint;

  /// No description provided for @friendsCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a BoLui friend code.'**
  String get friendsCodeInvalid;

  /// No description provided for @friendsBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked people'**
  String get friendsBlockedTitle;

  /// No description provided for @friendsBlockedEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get friendsBlockedEmpty;

  /// No description provided for @friendsRequestsIn.
  ///
  /// In en, this message translates to:
  /// **'Requests ({count})'**
  String friendsRequestsIn(int count);

  /// No description provided for @friendsRequestsOut.
  ///
  /// In en, this message translates to:
  /// **'Sent ({count})'**
  String friendsRequestsOut(int count);

  /// No description provided for @friendsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Friends} =1{1 friend} other{{count} friends}}'**
  String friendsCount(int count);

  /// No description provided for @friendsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No friends yet. Add one by username, friend code or QR.'**
  String get friendsEmpty;

  /// No description provided for @friendsWantsToBeFriends.
  ///
  /// In en, this message translates to:
  /// **'@{username} wants to be friends'**
  String friendsWantsToBeFriends(String username);

  /// No description provided for @friendsNowFriends.
  ///
  /// In en, this message translates to:
  /// **'You and {name} are now friends'**
  String friendsNowFriends(String name);

  /// No description provided for @friendsRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent to {name}'**
  String friendsRequestSent(String name);

  /// No description provided for @friendsRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get friendsRequested;

  /// No description provided for @friendsTag.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friendsTag;

  /// No description provided for @friendsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get friendsRemove;

  /// No description provided for @friendsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from your friends?'**
  String friendsRemoveTitle(String name);

  /// No description provided for @friendsRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They are not told. You stop seeing each other\'s posts shared with friends.'**
  String get friendsRemoveBody;

  /// No description provided for @friendsRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer your friend'**
  String friendsRemoved(String name);

  /// No description provided for @friendsBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get friendsBlock;

  /// No description provided for @friendsBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String friendsBlockTitle(String name);

  /// No description provided for @friendsBlockBody.
  ///
  /// In en, this message translates to:
  /// **'They can\'t find you or send you requests, and you both stop seeing each other\'s posts. Your friendship ends. Shared groups stay.'**
  String get friendsBlockBody;

  /// No description provided for @friendsBlocked.
  ///
  /// In en, this message translates to:
  /// **'{name} is blocked'**
  String friendsBlocked(String name);

  /// No description provided for @friendsUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get friendsUnblock;

  /// No description provided for @friendsUnblocked.
  ///
  /// In en, this message translates to:
  /// **'{name} is unblocked'**
  String friendsUnblocked(String name);

  /// No description provided for @friendsByUsername.
  ///
  /// In en, this message translates to:
  /// **'By username'**
  String get friendsByUsername;

  /// No description provided for @friendsUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'username'**
  String get friendsUsernameHint;

  /// No description provided for @friendsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get friendsSearch;

  /// No description provided for @friendsNoUser.
  ///
  /// In en, this message translates to:
  /// **'No one with that username.'**
  String get friendsNoUser;

  /// No description provided for @friendsByCode.
  ///
  /// In en, this message translates to:
  /// **'By friend code'**
  String get friendsByCode;

  /// No description provided for @friendsCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. K7Q2MZ9D'**
  String get friendsCodeHint;

  /// No description provided for @friendsSendShort.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get friendsSendShort;

  /// No description provided for @friendsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a friend request?'**
  String get friendsConfirmTitle;

  /// No description provided for @friendsConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This code belongs to a BoLui user. They see your display name and username, and can accept or decline.'**
  String get friendsConfirmBody;

  /// No description provided for @friendsCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Friend code'**
  String get friendsCodeLabel;

  /// No description provided for @friendsSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send friend request'**
  String get friendsSendRequest;

  /// No description provided for @groupsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get groupsCreate;

  /// No description provided for @groupsCreateBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a name your friends will recognise. You can rename it later.'**
  String get groupsCreateBody;

  /// No description provided for @groupsJoin.
  ///
  /// In en, this message translates to:
  /// **'Join group'**
  String get groupsJoin;

  /// No description provided for @groupsJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Type the group code (like GRP-7KQ2) or scan its QR. The owner approves your request.'**
  String get groupsJoinHint;

  /// No description provided for @groupsScan.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get groupsScan;

  /// No description provided for @groupsScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a group QR'**
  String get groupsScanTitle;

  /// No description provided for @groupsScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the group QR (Group → QR).'**
  String get groupsScanHint;

  /// No description provided for @groupsAskToJoin.
  ///
  /// In en, this message translates to:
  /// **'Ask to join'**
  String get groupsAskToJoin;

  /// No description provided for @groupsCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'A group code looks like GRP-7KQ2.'**
  String get groupsCodeInvalid;

  /// No description provided for @groupsJoinSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent to {group}. The owner will approve it.'**
  String groupsJoinSent(String group);

  /// No description provided for @groupsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} groups'**
  String groupsCount(int count, int max);

  /// No description provided for @groupsYours.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get groupsYours;

  /// No description provided for @groupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Create one, or ask to join with a code from a friend.'**
  String get groupsEmpty;

  /// No description provided for @groupsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get groupsEmptyTitle;

  /// No description provided for @groupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupNameLabel;

  /// No description provided for @groupNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 40 characters.'**
  String get groupNameTooLong;

  /// No description provided for @groupMembersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String groupMembersCount(int count);

  /// No description provided for @groupMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members ({count} of {max})'**
  String groupMembersTitle(int count, int max);

  /// No description provided for @groupOwnerTag.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get groupOwnerTag;

  /// No description provided for @groupYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String groupYou(String name);

  /// No description provided for @groupNotFound.
  ///
  /// In en, this message translates to:
  /// **'This group is gone, or you are no longer a member.'**
  String get groupNotFound;

  /// No description provided for @groupCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Group code'**
  String get groupCodeLabel;

  /// No description provided for @groupCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Share the code or QR. People ask to join with it; you approve.'**
  String get groupCodeHint;

  /// No description provided for @groupCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get groupCopyCode;

  /// No description provided for @groupCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get groupCodeCopied;

  /// No description provided for @groupShowQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR'**
  String get groupShowQr;

  /// No description provided for @groupQrHint.
  ///
  /// In en, this message translates to:
  /// **'Scan with BoLui: Groups → Join group → Scan QR.'**
  String get groupQrHint;

  /// No description provided for @groupShareText.
  ///
  /// In en, this message translates to:
  /// **'Join my BoLui group {name} with the code {code}.'**
  String groupShareText(String name, String code);

  /// No description provided for @groupRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Asking to join ({count})'**
  String groupRequestsTitle(int count);

  /// No description provided for @groupApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get groupApprove;

  /// No description provided for @groupApproved.
  ///
  /// In en, this message translates to:
  /// **'{name} joined the group'**
  String groupApproved(String name);

  /// No description provided for @groupRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get groupRemoveMember;

  /// No description provided for @groupRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from {group}?'**
  String groupRemoveTitle(String name, String group);

  /// No description provided for @groupRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They see once that they were removed. They can ask to join again with the code.'**
  String get groupRemoveBody;

  /// No description provided for @groupMemberRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} was removed'**
  String groupMemberRemoved(String name);

  /// No description provided for @groupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupLeave;

  /// No description provided for @groupLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {group}?'**
  String groupLeaveTitle(String group);

  /// No description provided for @groupLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You stop seeing the group\'s posts and leaderboard. You can ask to join again with the code.'**
  String get groupLeaveBody;

  /// No description provided for @groupLeaveOwnerBody.
  ///
  /// In en, this message translates to:
  /// **'You are the owner. The member who joined earliest becomes the owner. If you are the last member, the group is deleted.'**
  String get groupLeaveOwnerBody;

  /// No description provided for @groupLeft.
  ///
  /// In en, this message translates to:
  /// **'You left {group}'**
  String groupLeft(String group);

  /// No description provided for @groupRename.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get groupRename;

  /// No description provided for @groupNewCode.
  ///
  /// In en, this message translates to:
  /// **'Make a new code'**
  String get groupNewCode;

  /// No description provided for @groupNewCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Make a new group code?'**
  String get groupNewCodeTitle;

  /// No description provided for @groupNewCodeBody.
  ///
  /// In en, this message translates to:
  /// **'{code} stops working. Requests already sent stay.'**
  String groupNewCodeBody(String code);

  /// No description provided for @groupNewCodeDone.
  ///
  /// In en, this message translates to:
  /// **'New code made'**
  String get groupNewCodeDone;

  /// No description provided for @groupRemovedNotice.
  ///
  /// In en, this message translates to:
  /// **'You were removed from {group}'**
  String groupRemovedNotice(String group);

  /// No description provided for @leaderboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTitle;

  /// No description provided for @leaderboardSoFar.
  ///
  /// In en, this message translates to:
  /// **'{month} (so far)'**
  String leaderboardSoFar(String month);

  /// No description provided for @leaderboardNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet this month'**
  String get leaderboardNoPayments;

  /// No description provided for @feedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Posts from friends and groups show here for 24 hours. Share a payment from its screen to post yours.'**
  String get feedEmpty;

  /// No description provided for @feedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No posts in the last 24 hours'**
  String get feedEmptyTitle;

  /// No description provided for @feedLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load posts'**
  String get feedLoadFailed;

  /// No description provided for @postTitle.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postTitle;

  /// No description provided for @postPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo not loaded. Tap to try again.'**
  String get postPhotoFailed;

  /// No description provided for @postDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get postDeleteTitle;

  /// No description provided for @postDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It disappears for everyone. The payment stays.'**
  String get postDeleteBody;

  /// No description provided for @postDeleted.
  ///
  /// In en, this message translates to:
  /// **'Post deleted'**
  String get postDeleted;

  /// No description provided for @postWhoReacted.
  ///
  /// In en, this message translates to:
  /// **'Who reacted'**
  String get postWhoReacted;

  /// No description provided for @postNoReactions.
  ///
  /// In en, this message translates to:
  /// **'No reactions yet.'**
  String get postNoReactions;

  /// No description provided for @reactionLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get reactionLike;

  /// No description provided for @reactionWow.
  ///
  /// In en, this message translates to:
  /// **'Wow'**
  String get reactionWow;

  /// No description provided for @reactionSame.
  ///
  /// In en, this message translates to:
  /// **'Same'**
  String get reactionSame;

  /// No description provided for @reactionOuch.
  ///
  /// In en, this message translates to:
  /// **'Ouch'**
  String get reactionOuch;

  /// No description provided for @reactionSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart'**
  String get reactionSmart;

  /// No description provided for @sharePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo (optional)'**
  String get sharePhoto;

  /// No description provided for @shareCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get shareCamera;

  /// No description provided for @shareGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get shareGallery;

  /// No description provided for @shareRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get shareRemovePhoto;

  /// No description provided for @sharePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'This photo could not be used. Try another one.'**
  String get sharePhotoFailed;

  /// No description provided for @shareCaption.
  ///
  /// In en, this message translates to:
  /// **'Caption (optional)'**
  String get shareCaption;

  /// No description provided for @shareCaptionHint.
  ///
  /// In en, this message translates to:
  /// **'Say something about it'**
  String get shareCaptionHint;

  /// No description provided for @shareCaptionTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most {max} characters.'**
  String shareCaptionTooLong(int max);

  /// No description provided for @shareAudience.
  ///
  /// In en, this message translates to:
  /// **'Who sees it'**
  String get shareAudience;

  /// No description provided for @shareNoAudience.
  ///
  /// In en, this message translates to:
  /// **'Pick Friends or at least one group.'**
  String get shareNoAudience;

  /// No description provided for @shareOwnTransfer.
  ///
  /// In en, this message translates to:
  /// **'Own transfers can\'t be shared.'**
  String get shareOwnTransfer;

  /// No description provided for @sharePost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get sharePost;

  /// No description provided for @sharePosted.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get sharePosted;

  /// No description provided for @shareAlreadyShared.
  ///
  /// In en, this message translates to:
  /// **'Already shared'**
  String get shareAlreadyShared;

  /// No description provided for @shareAlreadySharedBody.
  ///
  /// In en, this message translates to:
  /// **'Posting again makes a second post.'**
  String get shareAlreadySharedBody;

  /// No description provided for @shareViewPost.
  ///
  /// In en, this message translates to:
  /// **'View post'**
  String get shareViewPost;

  /// No description provided for @deleteAlsoPostTitle.
  ///
  /// In en, this message translates to:
  /// **'Also delete the post?'**
  String get deleteAlsoPostTitle;

  /// No description provided for @deleteAlsoPostBody.
  ///
  /// In en, this message translates to:
  /// **'You shared this payment. The post is a copy and stays unless you delete it too.'**
  String get deleteAlsoPostBody;

  /// No description provided for @deleteKeepPost.
  ///
  /// In en, this message translates to:
  /// **'Keep post'**
  String get deleteKeepPost;

  /// No description provided for @deletePostToo.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePostToo;

  /// No description provided for @deletePostFailed.
  ///
  /// In en, this message translates to:
  /// **'The post could not be deleted. Delete it from the feed when you are online.'**
  String get deletePostFailed;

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
  /// **'Only shops are used for crowd suggestions.'**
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

  /// No description provided for @planUsedPctOver.
  ///
  /// In en, this message translates to:
  /// **'>{pct}%'**
  String planUsedPctOver(int pct);

  /// No description provided for @planMoreThanIncome.
  ///
  /// In en, this message translates to:
  /// **'More than your income'**
  String get planMoreThanIncome;

  /// No description provided for @planNoCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'Categories show up here once this month has payments.'**
  String get planNoCategoriesYet;

  /// No description provided for @planNoPercent.
  ///
  /// In en, this message translates to:
  /// **'–'**
  String get planNoPercent;

  /// No description provided for @planUncategorized.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 uncategorised payment} other{{count} uncategorised payments}}'**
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

  /// No description provided for @planAddIncome.
  ///
  /// In en, this message translates to:
  /// **'Add your income to see your 50/30/20 plan.'**
  String get planAddIncome;

  /// No description provided for @planBucketsTitle.
  ///
  /// In en, this message translates to:
  /// **'Buckets'**
  String get planBucketsTitle;

  /// No description provided for @planCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get planCategoriesTitle;

  /// No description provided for @planNoCategorySpend.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {bucket} this month.'**
  String planNoCategorySpend(String bucket);

  /// No description provided for @planPaymentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment} other{{count} payments}}'**
  String planPaymentCount(int count);

  /// No description provided for @planShareOfBucket.
  ///
  /// In en, this message translates to:
  /// **'{pct}% of {bucket}'**
  String planShareOfBucket(int pct, String bucket);

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInHeading.
  ///
  /// In en, this message translates to:
  /// **'Sign in to BoLui'**
  String get signInHeading;

  /// No description provided for @signInIntro.
  ///
  /// In en, this message translates to:
  /// **'Sync your payments and use friends, groups and AI suggestions. Capture, Check payments and your plan work without an account.'**
  String get signInIntro;

  /// No description provided for @signInEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInEmailLabel;

  /// No description provided for @signInEmailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get signInEmailHint;

  /// No description provided for @signInSendCode.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get signInSendCode;

  /// No description provided for @signInLegal.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a one-time code. By continuing you agree to the {link}.'**
  String signInLegal(String link);

  /// No description provided for @signInVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get signInVerifyTitle;

  /// No description provided for @signInCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get signInCodeLabel;

  /// No description provided for @signInCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code we sent to {email}.'**
  String signInCodeSent(String email);

  /// No description provided for @signInGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get signInGoBack;

  /// No description provided for @signInCodeResent.
  ///
  /// In en, this message translates to:
  /// **'We sent a new code.'**
  String get signInCodeResent;

  /// No description provided for @signInClerkMissing.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is not set up in this build.'**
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
  /// **'Remove this phone\'s data'**
  String get diffAccountRemove;

  /// No description provided for @diffAccountRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Payments and settings from the other account are deleted from this phone. This account\'s data downloads.'**
  String get diffAccountRemoveBody;

  /// No description provided for @diffAccountKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep and merge'**
  String get diffAccountKeep;

  /// No description provided for @diffAccountKeepBody.
  ///
  /// In en, this message translates to:
  /// **'Payments and settings on this phone are uploaded into this account, even though they came from another account.'**
  String get diffAccountKeepBody;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'What BoLui uploads'**
  String get consentTitle;

  /// No description provided for @consentIntro.
  ///
  /// In en, this message translates to:
  /// **'To sync, BoLui uploads these to your account:'**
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
  /// **'Waiting payments, the notification log and dropped notifications stay on this phone. Only the text of each new payment notification is sent to BoLui\'s server and Anthropic for AI reading, with your own names hidden as [ME]; it is not stored there.'**
  String get consentStays;

  /// No description provided for @consentPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Only you can see the notification text. Signed out, nothing is sent for AI reading. You can delete your account at any time in Settings.'**
  String get consentPrivacy;

  /// No description provided for @consentSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your setup'**
  String get consentSetupTitle;

  /// No description provided for @consentStepEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get consentStepEmail;

  /// No description provided for @consentStepAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree to upload'**
  String get consentStepAgree;

  /// No description provided for @consentStepAgreeBody.
  ///
  /// In en, this message translates to:
  /// **'Payments, categories and settings sync to your account'**
  String get consentStepAgreeBody;

  /// No description provided for @consentStepProfile.
  ///
  /// In en, this message translates to:
  /// **'Pick a username'**
  String get consentStepProfile;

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

  /// No description provided for @accountProfileSection.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get accountProfileSection;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of BoLui?'**
  String get accountSignOutTitle;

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

  /// No description provided for @syncHistorySection.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get syncHistorySection;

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

  /// No description provided for @insightsSpentIn.
  ///
  /// In en, this message translates to:
  /// **'Spent in {month}'**
  String insightsSpentIn(String month);

  /// No description provided for @insightsLessThan.
  ///
  /// In en, this message translates to:
  /// **'{amount} ({percent}) less than {month}'**
  String insightsLessThan(String amount, String percent, String month);

  /// No description provided for @insightsMoreThan.
  ///
  /// In en, this message translates to:
  /// **'{amount} ({percent}) more than {month}'**
  String insightsMoreThan(String amount, String percent, String month);

  /// No description provided for @insightsSameAs.
  ///
  /// In en, this message translates to:
  /// **'About the same as {month}'**
  String insightsSameAs(String month);

  /// No description provided for @insightsPercentLess.
  ///
  /// In en, this message translates to:
  /// **'{percent} less than {month}'**
  String insightsPercentLess(String percent, String month);

  /// No description provided for @insightsPercentMore.
  ///
  /// In en, this message translates to:
  /// **'{percent} more than {month}'**
  String insightsPercentMore(String percent, String month);

  /// No description provided for @insightsInMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} in {month}'**
  String insightsInMonth(String amount, String month);

  /// No description provided for @insightsMonthsTitle.
  ///
  /// In en, this message translates to:
  /// **'Summaries'**
  String get insightsMonthsTitle;

  /// No description provided for @insightsSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get insightsSpent;

  /// No description provided for @insightsFactBuckets.
  ///
  /// In en, this message translates to:
  /// **'Buckets'**
  String get insightsFactBuckets;

  /// No description provided for @insightsFactSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate'**
  String get insightsFactSavingsRate;

  /// No description provided for @insightsFactCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get insightsFactCategories;

  /// No description provided for @insightsFactTopShops.
  ///
  /// In en, this message translates to:
  /// **'Top shops'**
  String get insightsFactTopShops;

  /// No description provided for @insightsFactSmallPayments.
  ///
  /// In en, this message translates to:
  /// **'Small payments'**
  String get insightsFactSmallPayments;

  /// No description provided for @insightsFactBills.
  ///
  /// In en, this message translates to:
  /// **'Bills and subscriptions'**
  String get insightsFactBills;

  /// No description provided for @insightsFactWeekends.
  ///
  /// In en, this message translates to:
  /// **'Weekends'**
  String get insightsFactWeekends;

  /// No description provided for @insightsFactLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest payment'**
  String get insightsFactLargest;

  /// No description provided for @insightsFactNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get insightsFactNoCategory;

  /// No description provided for @insightsFactLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get insightsFactLeaderboard;

  /// No description provided for @insightsFactIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get insightsFactIncome;

  /// No description provided for @insightsFactOther.
  ///
  /// In en, this message translates to:
  /// **'Fact'**
  String get insightsFactOther;

  /// No description provided for @stateOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get stateOfflineTitle;

  /// No description provided for @stateErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get stateErrorTitle;

  /// No description provided for @friendsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No friends yet'**
  String get friendsEmptyTitle;

  /// No description provided for @friendsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add one by username, friend code or QR.'**
  String get friendsEmptyBody;

  /// No description provided for @groupNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Group not found'**
  String get groupNotFoundTitle;

  /// No description provided for @insightsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'BoLui writes one on the 1st of each month for the month before.'**
  String get insightsEmptyBody;

  /// No description provided for @friendsBlockedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No one blocked'**
  String get friendsBlockedEmptyTitle;

  /// No description provided for @friendsCodeInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Code not recognised'**
  String get friendsCodeInvalidTitle;

  /// No description provided for @syncIssuesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sync issues'**
  String get syncIssuesEmptyTitle;

  /// No description provided for @syncIssuesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Changes the server could not accept show here.'**
  String get syncIssuesEmptyBody;

  /// No description provided for @logEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Notifications from your payment apps show here.'**
  String get logEmptyBody;

  /// No description provided for @activityAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get activityAllTime;

  /// No description provided for @activityEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Payments show up here after you check them.'**
  String get activityEmptyBody;

  /// No description provided for @activityNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try another shop, note or category.'**
  String get activityNoResultsBody;

  /// No description provided for @activityClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get activityClearFilters;

  /// No description provided for @addPaymentDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get addPaymentDate;

  /// No description provided for @addPaymentNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Add a name'**
  String get addPaymentNamePlaceholder;

  /// No description provided for @activityChartDay.
  ///
  /// In en, this message translates to:
  /// **'{day}: {amount}'**
  String activityChartDay(String day, String amount);

  /// No description provided for @meInsightsCardBody.
  ///
  /// In en, this message translates to:
  /// **'See how each month compared and where your money went.'**
  String get meInsightsCardBody;

  /// No description provided for @meInsightsAction.
  ///
  /// In en, this message translates to:
  /// **'View insights'**
  String get meInsightsAction;

  /// No description provided for @settingsFooterVersion.
  ///
  /// In en, this message translates to:
  /// **'BoLui {version}'**
  String settingsFooterVersion(String version);

  /// No description provided for @settingsFooterUserId.
  ///
  /// In en, this message translates to:
  /// **'User ID {id}'**
  String settingsFooterUserId(String id);

  /// No description provided for @notifPostsSection.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get notifPostsSection;

  /// No description provided for @notifTrackingStopped.
  ///
  /// In en, this message translates to:
  /// **'Payment tracking stopped'**
  String get notifTrackingStopped;

  /// No description provided for @notifTrackingStoppedHint.
  ///
  /// In en, this message translates to:
  /// **'From this phone when BoLui stops reading notifications'**
  String get notifTrackingStoppedHint;

  /// No description provided for @notifAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get notifAlwaysOn;

  /// No description provided for @signInUseDifferentEmail.
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get signInUseDifferentEmail;

  /// No description provided for @consentStaysWaiting.
  ///
  /// In en, this message translates to:
  /// **'Payments waiting to be checked'**
  String get consentStaysWaiting;

  /// No description provided for @consentStaysLog.
  ///
  /// In en, this message translates to:
  /// **'The notification log'**
  String get consentStaysLog;

  /// No description provided for @consentStaysDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped notifications'**
  String get consentStaysDropped;

  /// No description provided for @consentAiNote.
  ///
  /// In en, this message translates to:
  /// **'Only the text of each new payment notification is sent to BoLui\'s server and Anthropic for AI reading, with your own names hidden as [ME]. It is not stored there.'**
  String get consentAiNote;

  /// No description provided for @updateBannerAction.
  ///
  /// In en, this message translates to:
  /// **'View update'**
  String get updateBannerAction;

  /// No description provided for @homeLeftToSpend.
  ///
  /// In en, this message translates to:
  /// **'Left to spend'**
  String get homeLeftToSpend;

  /// No description provided for @homeOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Over this month\'s limit'**
  String get homeOverLimit;

  /// No description provided for @homePerDay.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day for the next {days} days'**
  String homePerDay(String amount, int days);

  /// No description provided for @homeOfLimit.
  ///
  /// In en, this message translates to:
  /// **'of your {limit} limit'**
  String homeOfLimit(String limit);

  /// No description provided for @homeOverOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} spent of your {limit} limit'**
  String homeOverOf(String spent, String limit);

  /// No description provided for @homeBasedOn.
  ///
  /// In en, this message translates to:
  /// **'Based on {month}\'s income'**
  String homeBasedOn(String month);

  /// No description provided for @homeAddIncome.
  ///
  /// In en, this message translates to:
  /// **'Add income to see what\'s left'**
  String get homeAddIncome;

  /// No description provided for @homeShowSpent.
  ///
  /// In en, this message translates to:
  /// **'Show what you spent'**
  String get homeShowSpent;

  /// No description provided for @homeShowLeft.
  ///
  /// In en, this message translates to:
  /// **'Show what\'s left to spend'**
  String get homeShowLeft;

  /// No description provided for @homeLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit {amount}'**
  String homeLimit(String amount);

  /// No description provided for @homeVsByDate.
  ///
  /// In en, this message translates to:
  /// **'by {date}'**
  String homeVsByDate(String date);

  /// No description provided for @planLeftThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Left of your income'**
  String get planLeftThisMonth;

  /// No description provided for @planLeftIn.
  ///
  /// In en, this message translates to:
  /// **'Left of {month}\'s income'**
  String planLeftIn(String month);

  /// No description provided for @planSpentIn.
  ///
  /// In en, this message translates to:
  /// **'Spent in {month}'**
  String planSpentIn(String month);

  /// No description provided for @planOverIncome.
  ///
  /// In en, this message translates to:
  /// **'Spent over your income'**
  String get planOverIncome;

  /// No description provided for @planOfIncome.
  ///
  /// In en, this message translates to:
  /// **'of {amount} income'**
  String planOfIncome(String amount);

  /// No description provided for @planSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get planSaved;

  /// No description provided for @planLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get planLeft;

  /// No description provided for @planLeftAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String planLeftAmount(String amount);

  /// No description provided for @planEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Once payments come in, this shows how your income splits into Needs, Wants and Savings.'**
  String get planEmptyBody;

  /// No description provided for @planCategoriesVsSoFar.
  ///
  /// In en, this message translates to:
  /// **'Change against {month} by this day'**
  String planCategoriesVsSoFar(String month);

  /// No description provided for @planCategoriesVs.
  ///
  /// In en, this message translates to:
  /// **'Change against {month}'**
  String planCategoriesVs(String month);

  /// No description provided for @planChangeMore.
  ///
  /// In en, this message translates to:
  /// **'{pct}% more than {month}'**
  String planChangeMore(int pct, String month);

  /// No description provided for @planChangeLess.
  ///
  /// In en, this message translates to:
  /// **'{pct}% less than {month}'**
  String planChangeLess(int pct, String month);

  /// No description provided for @errPhotoUpload.
  ///
  /// In en, this message translates to:
  /// **'The photo couldn\'t be uploaded. Try again, or remove it and post without a photo.'**
  String get errPhotoUpload;

  /// No description provided for @monthToNow.
  ///
  /// In en, this message translates to:
  /// **'{start} – Now'**
  String monthToNow(String start);

  /// No description provided for @homeFeedTitle.
  ///
  /// In en, this message translates to:
  /// **'From friends'**
  String get homeFeedTitle;

  /// No description provided for @monthPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a month'**
  String get monthPickerTitle;

  /// No description provided for @monthPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Pick another month'**
  String get monthPickerHint;

  /// No description provided for @meSocialSection.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get meSocialSection;

  /// No description provided for @myPostsGroupsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group you left} other{{count} groups you left}}'**
  String myPostsGroupsLeft(int count);

  /// No description provided for @myPostsSharedWith.
  ///
  /// In en, this message translates to:
  /// **'Shared with {audience}'**
  String myPostsSharedWith(String audience);

  /// No description provided for @myPostsNoReactions.
  ///
  /// In en, this message translates to:
  /// **'No reactions yet'**
  String get myPostsNoReactions;

  /// No description provided for @myPostsOptions.
  ///
  /// In en, this message translates to:
  /// **'Post options'**
  String get myPostsOptions;

  /// No description provided for @myPostsView.
  ///
  /// In en, this message translates to:
  /// **'View post'**
  String get myPostsView;

  /// No description provided for @myPostsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get myPostsDelete;

  /// No description provided for @profilePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhotoTitle;

  /// No description provided for @profilePhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Friends and group members see it next to your name.'**
  String get profilePhotoBody;

  /// No description provided for @profilePhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get profilePhotoChoose;

  /// No description provided for @profilePhotoTake.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get profilePhotoTake;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated'**
  String get profilePhotoSaved;

  /// No description provided for @profilePhotoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Profile photo removed'**
  String get profilePhotoRemoved;

  /// No description provided for @profilePhotoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading your photo'**
  String get profilePhotoUploading;

  /// No description provided for @profilePhotoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo couldn\'t be uploaded. Try again.'**
  String get profilePhotoUploadFailed;

  /// No description provided for @profilePhotoView.
  ///
  /// In en, this message translates to:
  /// **'View photo'**
  String get profilePhotoView;

  /// No description provided for @photoCropTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop photo'**
  String get photoCropTitle;

  /// No description provided for @photoCropPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get photoCropPortrait;

  /// No description provided for @photoCropLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get photoCropLandscape;

  /// No description provided for @photoCropSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get photoCropSquare;

  /// No description provided for @photoCropDone.
  ///
  /// In en, this message translates to:
  /// **'Use photo'**
  String get photoCropDone;

  /// No description provided for @photoViewerFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo not loaded.'**
  String get photoViewerFailed;

  /// No description provided for @postPhotoOpen.
  ///
  /// In en, this message translates to:
  /// **'Open photo'**
  String get postPhotoOpen;

  /// No description provided for @yourPostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your posts'**
  String get yourPostsTitle;

  /// No description provided for @postHoursLeft.
  ///
  /// In en, this message translates to:
  /// **'{hours}h left'**
  String postHoursLeft(int hours);

  /// No description provided for @postMinutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m left'**
  String postMinutesLeft(int minutes);

  /// No description provided for @archiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveTitle;

  /// No description provided for @archiveRowBody.
  ///
  /// In en, this message translates to:
  /// **'Your posts after their 24 hours'**
  String get archiveRowBody;

  /// No description provided for @archiveEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing in your archive'**
  String get archiveEmptyTitle;

  /// No description provided for @archiveEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your posts move here after 24 hours, when friends and groups no longer see them.'**
  String get archiveEmptyBody;

  /// No description provided for @archiveLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your archive'**
  String get archiveLoadFailed;

  /// No description provided for @shareVisibleFor.
  ///
  /// In en, this message translates to:
  /// **'Friends and groups see it for 24 hours. Then it moves to your archive.'**
  String get shareVisibleFor;

  /// No description provided for @devDataSection.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get devDataSection;

  /// No description provided for @devResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get devResetTitle;

  /// No description provided for @devResetDescription.
  ///
  /// In en, this message translates to:
  /// **'On this phone and the server. Your account stays.'**
  String get devResetDescription;

  /// No description provided for @devResetSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all data?'**
  String get devResetSheetTitle;

  /// No description provided for @devResetSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Your payments, waiting payments, posts and their photos, profile photo, friends, groups, insights, inbox, categories and plan are deleted from this phone and the server. Your account, username and consent stay, as if you had just signed up. This can\'t be undone.'**
  String get devResetSheetBody;

  /// No description provided for @devResetSheetBodyOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re not signed in, so only this phone\'s data is deleted: payments, waiting payments, categories and plan. This can\'t be undone.'**
  String get devResetSheetBodyOffline;

  /// No description provided for @devResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get devResetConfirm;

  /// No description provided for @devResetDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting…'**
  String get devResetDeleting;

  /// No description provided for @devResetProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your data'**
  String get devResetProgressTitle;

  /// No description provided for @devResetStepServer.
  ///
  /// In en, this message translates to:
  /// **'Deleting from the server'**
  String get devResetStepServer;

  /// No description provided for @devResetStepPhone.
  ///
  /// In en, this message translates to:
  /// **'Clearing this phone'**
  String get devResetStepPhone;

  /// No description provided for @devResetStepSync.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get devResetStepSync;

  /// No description provided for @devResetDone.
  ///
  /// In en, this message translates to:
  /// **'All data deleted'**
  String get devResetDone;

  /// No description provided for @devFillTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill with sample data'**
  String get devFillTitle;

  /// No description provided for @devFillDescription.
  ///
  /// In en, this message translates to:
  /// **'Payments of a student in Sunway, for a range of 2026'**
  String get devFillDescription;

  /// No description provided for @devFillSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill with sample data'**
  String get devFillSheetTitle;

  /// No description provided for @devFillSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Salary, rent, food, groceries, Grab, bills, shopping, savings, and meals split with friends. Only payments not here yet are added, and they sync to your account. Delete all data removes them.'**
  String get devFillSheetBody;

  /// No description provided for @devFillConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add sample data'**
  String get devFillConfirm;

  /// No description provided for @devFillProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Adding sample payments'**
  String get devFillProgressTitle;

  /// No description provided for @devFillAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding payments… {done} of {total}'**
  String devFillAdding(String done, String total);

  /// No description provided for @devFillSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing… {done} of {total}'**
  String devFillSyncing(String done, String total);

  /// No description provided for @devFillDoneNotSynced.
  ///
  /// In en, this message translates to:
  /// **'{count} payments added. They sync next time you\'re online.'**
  String devFillDoneNotSynced(String count);

  /// No description provided for @devFillExists.
  ///
  /// In en, this message translates to:
  /// **'This range already has its sample data.'**
  String get devFillExists;

  /// No description provided for @devWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Add 3–5 waiting payments'**
  String get devWaitingTitle;

  /// No description provided for @devWaitingDescription.
  ///
  /// In en, this message translates to:
  /// **'Cards to check, read like real notifications'**
  String get devWaitingDescription;

  /// No description provided for @devWaitingDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new payments to check} =1{1 payment to check} other{{count} payments to check}}'**
  String devWaitingDone(int count);

  /// No description provided for @devFillYear.
  ///
  /// In en, this message translates to:
  /// **'Whole 2026'**
  String get devFillYear;

  /// No description provided for @devFillThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get devFillThreeMonths;

  /// No description provided for @devFillMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get devFillMonth;

  /// No description provided for @devFillRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – Now'**
  String devFillRange(String start);

  /// No description provided for @devFillDoneSignedOut.
  ///
  /// In en, this message translates to:
  /// **'{count} payments added. Sign in to sync them and get insights.'**
  String devFillDoneSignedOut(String count);

  /// No description provided for @devFillDoneInsights.
  ///
  /// In en, this message translates to:
  /// **'{count} payments added, {insights, plural, =0{no insights written} =1{1 insight written} other{{insights} insights written}}'**
  String devFillDoneInsights(String count, int insights);

  /// No description provided for @devFillInsightsFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} payments added, but insights stopped: {reason}'**
  String devFillInsightsFailed(String count, String reason);

  /// No description provided for @devInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Generate insights'**
  String get devInsightsTitle;

  /// No description provided for @devInsightsDescription.
  ///
  /// In en, this message translates to:
  /// **'Last month and this month, written by AI now'**
  String get devInsightsDescription;

  /// No description provided for @devInsightsProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'AI insights'**
  String get devInsightsProgressTitle;

  /// No description provided for @devInsightsSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing payments…'**
  String get devInsightsSyncing;

  /// No description provided for @devInsightsWriting.
  ///
  /// In en, this message translates to:
  /// **'Generating insights {current}/{total}…'**
  String devInsightsWriting(int current, int total);

  /// No description provided for @devInsightsDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No payments to write insights from} =1{1 insight written} other{{count} insights written}}'**
  String devInsightsDone(int count);

  /// No description provided for @devInsightsSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to generate insights.'**
  String get devInsightsSignedOut;

  /// No description provided for @devInsightsNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Payments did not sync, so no insights were written. {reason}'**
  String devInsightsNotSynced(String reason);

  /// No description provided for @devInsightsFailed.
  ///
  /// In en, this message translates to:
  /// **'Insights stopped: {reason}'**
  String devInsightsFailed(String reason);

  /// No description provided for @devInsightsAiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The AI could not write the summary. Try again later.'**
  String get devInsightsAiUnavailable;

  /// No description provided for @devInsightsRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Insights can be generated 15 times an hour. Try again later.'**
  String get devInsightsRateLimited;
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
