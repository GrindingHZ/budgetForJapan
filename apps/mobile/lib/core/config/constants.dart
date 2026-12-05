/// Appendix A – constants and word lists. Code reads thresholds from here,
/// never from literals (TR-SUG-04). Pure Dart: both isolates and domain rules use it.
abstract final class AppConstants {
  /// BR-CHK-02: Undo / hold window.
  static const Duration undoWindow = Duration(seconds: 6);

  /// BR-DUP-02: dedup time bucket.
  static const Duration dedupBucket = Duration(minutes: 30);

  /// BR-DUP-03: same-amount window, before and after (inclusive).
  static const Duration sameAmountWindow = Duration(minutes: 5);

  /// BR-DUP-04: drop memory.
  static const Duration dropMemory = Duration(days: 30);

  /// 12.3: native queue max attempts.
  static const int queueMaxAttempts = 5;

  /// BR-CAP-03: notification log size.
  static const int notificationLogSize = 200;

  /// TR-CAP-03: health check, rebind burst and watchdog (native values mirror these).
  static const Duration healthCheck = Duration(seconds: 90);
  static const List<Duration> rebindBurst = [
    Duration.zero,
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];
  static const Duration watchdog = Duration(minutes: 15);
  static const Duration watchdogXiaomi = Duration(minutes: 30);

  /// BR-MEM-01: memory window.
  static const Duration memoryWindow = Duration(days: 90);

  /// BR-MEM-02: memory minimum n.
  static const int memoryMinN = 3;

  /// BR-MEM-02, BR-CRD-02: pick and chip thresholds, in percent. Compare as
  /// `count * 100 >= n * pickPercent` in integers (TR-SUG-04).
  static const int pickPercent = 70;
  static const int chipPercent = 30;

  /// BR-SUG-01: max chips.
  static const int maxChips = 3;

  /// BR-SUG-02: suggestion wait before showing.
  static const Duration suggestionWait = Duration(seconds: 3);

  /// BR-CRD-02: crowd minimum voters.
  static const int crowdMinVoters = 5;

  /// BR-AIG-03 / BR-AIX-05: AI minimum confidence for a category, a type or
  /// a counterparty.
  static const double aiMinConfidence = 0.5;

  /// BR-AIX-05: "Might not be a payment" from this confidence.
  static const double aiNotPaymentConfidence = 0.8;

  /// ADR 0025: the longest a card no rule knew stays hidden while the AI
  /// reads it.
  static const Duration aiReadingHold = Duration(minutes: 10);

  /// TR-SUG-03: local crowd answer cache.
  static const Duration localSuggestionCache = Duration(days: 7);

  /// TR-SUG-03: lookup batch size.
  static const int lookupBatchSize = 50;

  /// BR-BUD-07: plan targets in percent.
  static const int needsPct = 50;
  static const int wantsPct = 30;
  static const int savingsPct = 20;

  /// BR-BUD-08: close-to-limit threshold in percent.
  static const int closeToLimitPercent = 80;

  /// BR-BUD-11: pace shown from this day of the month.
  static const int paceFromDay = 5;

  /// BR-ACC-03/05: username.
  static const int usernameMin = 3;
  static const int usernameMax = 20;
  static final RegExp usernamePattern = RegExp(r'^[a-z][a-z0-9_.]{2,19}$');
  static const Duration usernameChangeEvery = Duration(days: 30);

  /// Display name / group name / category name lengths.
  static const int displayNameMax = 40;
  static const int groupNameMax = 40;
  static const int categoryNameMax = 30;

  /// BR-FRD: friends max; request expiry; resend wait.
  static const int friendsMax = 500;
  static const Duration friendRequestExpiry = Duration(days: 30);
  static const Duration friendResendWait = Duration(days: 7);

  /// BR-GRP: groups per user; members per group; join request expiry.
  static const int groupsPerUser = 5;
  static const int membersPerGroup = 10;
  static const Duration joinRequestExpiry = Duration(days: 7);

  /// BR-GRP-02: group code "GRP-" + 4 chars from this alphabet.
  static const String groupCodePrefix = 'GRP-';
  static const String groupCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int groupCodeLength = 4;

  /// BR-PST-03: caption; photo size; photo long edge.
  static const int captionMax = 280;
  static const int photoMaxBytes = 5 * 1024 * 1024;
  static const int photoLongEdge = 1600;

  /// TR-MED-01 / TR-FED-02: upload and view URL lifetimes.
  static const Duration uploadUrlLifetime = Duration(minutes: 15);
  static const Duration viewUrlLifetime = Duration(minutes: 60);

  /// 7.5: reaction push throttle (1 per post per window).
  static const Duration reactionPushThrottle = Duration(minutes: 10);

  /// 12.6: sync push batch / pull page / periodic.
  static const int syncPushBatch = 200;
  static const int syncPullPage = 500;
  static const Duration syncPeriodic = Duration(minutes: 15);

  /// TR-SYN-04: debounce after a save or edit.
  static const Duration syncDebounce = Duration(seconds: 3);

  /// TR-SYN-11: future clock clamp.
  static const Duration futureClockClamp = Duration(minutes: 5);

  /// TR-SYN-06: tombstone retention.
  static const Duration tombstoneRetention = Duration(days: 90);

  /// Insight summary limits (BR-INS-03).
  static const int insightMaxWords = 120;

  /// Home: latest payments shown.
  static const int homeLatestCount = 5;
}

/// Package names of the apps with exact rules (BR-CAP-05).
abstract final class PaymentPackages {
  static const String maybank = 'com.maybank2u.life';
  static const String tng = 'my.com.tngdigital.ewallet';
  static const String grab = 'com.grabtaxi.passenger';
  static const String googleWallet = 'com.google.android.apps.walletnfcrel';
}

/// Appendix A word lists (BR-KEY-02). Whole words, any case.
abstract final class CounterpartyWords {
  static const List<String> business = [
    'SDN BHD',
    'SDN. BHD.',
    'S/B',
    'BHD',
    'BERHAD',
    'PLT',
    'ENTERPRISE',
    'ENT',
    'TRADING',
    'RESOURCES',
    'HOLDINGS',
    'RESTORAN',
    'RESTAURANT',
    'CAFE',
    'CAFÉ',
    'KOPITIAM',
    'BAKERY',
    'MART',
    'MINIMARKET',
    'SUPERMARKET',
    'HYPERMARKET',
    'STORE',
    'SHOP',
    'KEDAI',
    'PHARMACY',
    'FARMASI',
    'CLINIC',
    'KLINIK',
    'HOSPITAL',
    'HOTEL',
    'STATION',
    'PETRONAS',
    'SHELL',
    'PETRON',
    'CALTEX',
    'BHPETROL',
    'GRAB',
    'FOODPANDA',
    'SHOPEE',
    'LAZADA',
    'TNB',
    'UNIFI',
    'MAXIS',
    'CELCOMDIGI',
    'U MOBILE',
    'ASTRO',
  ];

  static const List<String> personMarkers = [
    'BIN',
    'BINTI',
    'BTE',
    'BT',
    'A/L',
    'A/P',
    'ANAK',
  ];
}
