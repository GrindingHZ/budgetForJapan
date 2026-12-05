import 'merchant_normalizer.dart';
import 'notification_parser.dart';
import 'parsed_expense.dart';
import 'types.dart';

/// Result of [PaymentRules.match].
sealed class RuleMatch {
  const RuleMatch();
}

/// What kind of counterparty an exact rule read (BR-KEY-02, second check).
/// Null when the rule's shape does not say.
enum RuleKind {
  /// Card purchase, "spent at", Grab merchant, Google Wallet tap.
  business,

  /// A transfer to or from a name.
  person,

  /// A "paid … to" / "payment of … to" merchant payment (QR or wallet pay).
  /// Business unless the name has a personal-name marker, because a DuitNow QR
  /// can also pay a person's own wallet (ADR 0017).
  merchantPayment,
}

/// The text has an amount. [format] tells if a strict rule or the catch-all read it.
/// [kind] is the counterparty kind of an exact rule (null for the catch-all or a rule
/// that does not say). [categoryHint] is a canonical category id the rule suggests,
/// for example `transport` for a Grab ride (Appendix C).
final class Matched extends RuleMatch {
  const Matched(this.expense, this.format, {this.kind, this.categoryHint});

  final ParsedExpense expense;
  final CaptureFormat format;
  final RuleKind? kind;
  final String? categoryHint;

  @override
  bool operator ==(Object other) =>
      other is Matched &&
      other.expense == expense &&
      other.format == format &&
      other.kind == kind &&
      other.categoryHint == categoryHint;

  @override
  int get hashCode => Object.hash(expense, format, kind, categoryHint);

  @override
  String toString() => 'Matched($expense, $format, $kind, $categoryHint)';
}

/// The text has no amount.
final class NoMatch extends RuleMatch {
  const NoMatch();

  @override
  bool operator ==(Object other) => other is NoMatch;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'NoMatch';
}

/// Match a letter in upper and lower case. Dart has no inline flag to switch case
/// off for one part of a pattern. So each rule is case sensitive and its words
/// go through this function.
String _ci(String word) => word.replaceAllMapped(
  RegExp(r'[a-zA-Z]'),
  (m) => '[${m[0]!.toLowerCase()}${m[0]!.toUpperCase()}]',
);

class _Rule {
  _Rule(
    String pattern,
    this.type, [
    this.fixedMerchant,
    this.kind,
    this.categoryHint,
  ]) : regex = RegExp(pattern);

  final RegExp regex;
  final TransactionType type;
  final String? fixedMerchant;
  final RuleKind? kind;
  final String? categoryHint;
}

/// Strict per-app regex rules first, then the catch-all [NotificationParser] for any text
/// with an RM or MYR amount (format unknown). Only a text with no amount is [NoMatch].
abstract final class PaymentRules {
  static const String _maybank = 'com.maybank2u.life';
  static const String _tng = 'my.com.tngdigital.ewallet';
  static const String _grab = 'com.grabtaxi.passenger';
  static const String _googleWallet = 'com.google.android.apps.walletnfcrel';

  static final String _amount =
      '${_ci('RM')}\\s*(?<amount>[\\d,]+(?:\\.\\d{1,2})?)';

  /// Shop name runs to a card tail, a "REF" or "View" sentence or the end.
  /// Dots inside names (Sdn. Bhd.) stay. A new sentence starts with a capital
  /// letter and a small letter. Only that check is case sensitive.
  static final String _merchant =
      '(?<merchant>.+?)(?='
      '\\s+${_ci('with')}\\s+${_ci('your')}\\b'
      '|\\s+${_ci('account')}\\s+${_ci('ending')}\\b'
      '|\\.+\\s*(?:${_ci('REF')}|${_ci('View')})\\b'
      '|\\.+\\s+(?!(?:${_ci('sdn')}|${_ci('bhd')}|${_ci('ltd')}|${_ci('co')}|${_ci('inc')})\\b)[A-Z][a-z]'
      '|\\.*\\s*\$)';

  /// Sender named before the verb, as in "ALI has transferred RM 10.00 to you".
  static const String _merchantFirst = '(?<merchant>.+?)';

  /// Grab: the shop runs to " was successful" (Appendix C grab_paid, assumed format).
  static final String _grabMerchant =
      '(?<merchant>.+?)(?=\\s+${_ci('was')}\\s+${_ci('successful')}\\b)';

  /// Google Wallet tap body: "RM 12.50 with Visa ••1234". The shop is the title.
  static final RegExp _walletTap = RegExp(
    '^\\s*(?:${_ci('RM')}|${_ci('MYR')})\\s*(?<amount>[\\d,]+(?:\\.\\d{1,2})?)\\s+${_ci('with')}\\b',
  );

  static final Map<String, List<_Rule>> _rules = {
    _maybank: [
      _Rule(
        '\\b${_ci('spent')}\\s+$_amount\\s+${_ci('at')}\\s+$_merchant',
        TransactionType.withdraw,
        null,
        RuleKind.business,
      ),
      _Rule(
        '\\b${_ci('payment')}\\s+${_ci('of')}\\s+$_amount\\s+${_ci('to')}\\s+$_merchant',
        TransactionType.withdraw,
        null,
        RuleKind.merchantPayment,
      ),
      _Rule(
        '\\b${_ci('paid')}\\s+$_amount\\s+${_ci('to')}\\s+$_merchant',
        TransactionType.withdraw,
        null,
        RuleKind.merchantPayment,
      ),
      _Rule(
        '\\b${_ci('transferred')}\\s+$_amount\\s+${_ci('to')}\\s+$_merchant',
        TransactionType.withdraw,
        null,
        RuleKind.person,
      ),
      _Rule(
        '\\b${_ci('withdrawn')}\\s+$_amount\\b',
        TransactionType.withdraw,
        'ATM withdrawal',
      ),
      _Rule(
        '\\b${_ci('received')}\\s+$_amount\\s+${_ci('from')}\\s+$_merchant',
        TransactionType.receive,
        null,
        RuleKind.person,
      ),
      _Rule(
        '\\b${_ci('received')}\\s+$_amount\\s+${_ci('in')}\\s+${_ci('your')}\\s+${_ci('account')}\\b',
        TransactionType.receive,
      ),
    ],
    _tng: [
      _Rule(
        '\\b${_ci('paid')}\\s+$_amount\\s+${_ci('to')}\\s+$_merchant',
        TransactionType.withdraw,
        null,
        RuleKind.merchantPayment,
      ),
      _Rule(
        '$_amount\\s+${_ci('has')}\\s+${_ci('been')}\\s+${_ci('successfully')}\\s+${_ci('transferred')}\\s+${_ci('to')}\\s+$_merchant',
        TransactionType.withdraw,
        null,
        RuleKind.person,
      ),
      _Rule(
        '$_amount\\s+${_ci('received')}\\s+${_ci('from')}\\s+$_merchant',
        TransactionType.receive,
        null,
        RuleKind.person,
      ),
      _Rule(
        '^$_merchantFirst\\s+${_ci('has')}\\s+${_ci('transferred')}\\s+$_amount\\s+${_ci('to')}\\s+${_ci('you')}\\b',
        TransactionType.receive,
        null,
        RuleKind.person,
      ),
    ],
    // Appendix C grab_paid and grab_ride (assumed formats until real samples).
    _grab: [
      _Rule(
        '\\b${_ci('payment')}\\s+${_ci('of')}\\s+$_amount\\s+${_ci('to')}\\s+$_grabMerchant',
        TransactionType.withdraw,
        null,
        RuleKind.business,
      ),
      _Rule(
        '\\b${_ci('ride')}\\b.*?$_amount\\s+${_ci('charged')}\\b',
        TransactionType.withdraw,
        'Grab',
        RuleKind.business,
        'transport',
      ),
    ],
    // A card tap body has no shop name: the title has it, so [match] reads it
    // with [_walletTap]. Without a title the tap reaches the catch-all as
    // "direction unclear" (Koban).
    _googleWallet: [],
  };

  static final Set<String> knownPackages = _rules.keys.toSet();

  /// Apps that start ticked in Payment apps when installed (BR-CAP-01).
  static const Set<String> preselectPackages = {
    _maybank,
    _tng,
    _grab,
    _googleWallet,
  };

  /// Read [text] (the notification body) of [packageName]. [title] is the
  /// notification title: Google Wallet puts the shop there (Appendix C gwallet_tap).
  static RuleMatch match(String packageName, String text, {String? title}) =>
      matchStrict(packageName, text, title: title) ?? matchGeneric(text);

  /// Only the strict rules of [packageName]: null when none reads [text].
  static Matched? matchStrict(
    String packageName,
    String text, {
    String? title,
  }) {
    if (packageName == _googleWallet) {
      final tap = _matchWalletTap(text, title);
      if (tap != null) return tap;
    }
    final appRules = _rules[packageName];
    if (appRules == null) return null;
    for (final rule in appRules) {
      final m = rule.regex.firstMatch(text);
      if (m == null) continue;
      final amount = NotificationParser.normalizeAmount(
        m.namedGroup('amount')!,
      );
      if (amount == null) continue;
      final merchant =
          rule.fixedMerchant ?? MerchantNormalizer.clean(_merchantOf(m));
      return Matched(
        ParsedExpense(
          amount: amount,
          currency: 'MYR',
          merchant: merchant,
          confidence: ParseConfidence.high,
          transactionType: rule.type,
        ),
        CaptureFormat.known,
        kind: rule.kind,
        categoryHint: rule.categoryHint,
      );
    }
    return null;
  }

  /// Google Wallet: amount from the body, shop from the title. Null when the
  /// title is blank or the body has another shape.
  static Matched? _matchWalletTap(String text, String? title) {
    final shop = MerchantNormalizer.clean(title);
    if (shop == null) return null;
    final m = _walletTap.firstMatch(text);
    if (m == null) return null;
    final amount = NotificationParser.normalizeAmount(m.namedGroup('amount')!);
    if (amount == null) return null;
    return Matched(
      ParsedExpense(
        amount: amount,
        currency: 'MYR',
        merchant: shop,
        confidence: ParseConfidence.high,
        transactionType: TransactionType.withdraw,
      ),
      CaptureFormat.known,
      kind: RuleKind.business,
    );
  }

  /// A rule without a shop name group gives null, like Kotlin runCatching.
  static String? _merchantOf(RegExpMatch m) {
    try {
      return m.namedGroup('merchant');
    } on ArgumentError {
      return null;
    }
  }

  /// The catch-all: any RM or MYR amount, format unknown.
  static RuleMatch matchGeneric(String text) {
    final parsed = NotificationParser.parse(text);
    if (parsed == null) return const NoMatch();
    return Matched(parsed, CaptureFormat.unknown);
  }
}
