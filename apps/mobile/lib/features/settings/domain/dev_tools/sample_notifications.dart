import '../../../../core/utils/money.dart';
import 'package:decimal/decimal.dart';

/// Developer options sample data: the person behind it and the notification
/// texts their bank and wallets send. A Monash University Malaysia student who
/// lives around Bandar Sunway, pays with MAE (Maybank), TNG eWallet and Grab,
/// and splits meals with five friends. Used by [SampleYear] (a year of saved
/// payments) and [WaitingPool] (waiting cards). The texts follow the shapes
/// the capture rules read (features/capture/domain/rules/payment_rules.dart).
abstract final class SampleApps {
  static const mae = 'com.maybank2u.life';
  static const tng = 'my.com.tngdigital.ewallet';
  static const grab = 'com.grabtaxi.passenger';
}

/// The five friends, as banks print their names.
abstract final class SampleFriends {
  static const mario = 'MARIO TANING';
  static const isaac = 'ISAAC TAN';
  static const evan = 'EVAN TEE';
  static const kevin = 'KEVIN ZAW';
  static const lawrence = 'LAWRENCE LEE';

  static const all = [mario, isaac, evan, kevin, lawrence];
}

/// Income, rent and savings counterparties.
abstract final class SampleParties {
  static const employer = 'UPSHOT CARDS';
  static const sideIncome = 'GREENSHEART SDN BHD';

  /// The room's landlord in Bandar Sunway. Rent includes Wi-Fi, so there is
  /// no Unifi or TIME bill.
  static const landlord = 'WONG KAH HOE';
  static const savings = 'MAYBANK SAVINGS POCKET';
}

/// One notification: the app that posted it, its text and title.
class SampleNotice {
  const SampleNotice(this.packageName, this.text, {this.title});

  final String packageName;
  final String text;
  final String? title;
}

/// Builds notification texts in the shapes MAE, TNG eWallet and Grab use.
/// Amounts are in sen, so the data stays exact.
abstract final class SampleTexts {
  /// 1250 → "12.50", 400000 → "4,000.00".
  static String rm(int sen) => Money.grouped(money(sen));

  /// 1250 → 12.50.
  static Decimal money(int sen) {
    final whole = sen ~/ 100;
    final cents = (sen % 100).toString().padLeft(2, '0');
    return Decimal.parse('$whole.$cents');
  }

  /// MAE debit card purchase.
  static SampleNotice maeCard(int sen, String shop) => SampleNotice(
    SampleApps.mae,
    "You've just spent RM ${rm(sen)} at $shop with your Maybank Debit Card "
    'Visa ending 3729.',
  );

  /// MAE DuitNow QR payment.
  static SampleNotice maeQr(int sen, String shop) => SampleNotice(
    SampleApps.mae,
    'M2U: You have successfully paid RM${rm(sen)} to $shop.',
  );

  /// MAE DuitNow transfer to a person or an account.
  static SampleNotice maeTransfer(int sen, String name, String ref) =>
      SampleNotice(
        SampleApps.mae,
        "You've transferred RM ${rm(sen)} to $name. REF: $ref",
      );

  /// Money into the MAE account.
  static SampleNotice maeReceived(int sen, String name, String ref) =>
      SampleNotice(
        SampleApps.mae,
        "You've received RM ${rm(sen)} from $name. REF: $ref",
      );

  /// TNG eWallet payment to a shop (QR or online).
  static SampleNotice tngPaid(int sen, String shop) => SampleNotice(
    SampleApps.tng,
    "You've paid RM ${rm(sen)} to $shop.",
    title: 'Payment successful',
  );

  /// TNG eWallet transfer to a person.
  static SampleNotice tngTransfer(int sen, String name) => SampleNotice(
    SampleApps.tng,
    'RM ${rm(sen)} has been successfully transferred to $name.',
    title: 'Transfer successful',
  );

  /// A person's transfer into TNG eWallet.
  static SampleNotice tngReceived(int sen, String name) => SampleNotice(
    SampleApps.tng,
    '$name has transferred RM ${rm(sen)} to you.',
    title: 'You received money',
  );

  /// TNG eWallet reload from the bank: an own transfer, not spending.
  static SampleNotice tngReload(int sen) => SampleNotice(
    SampleApps.tng,
    "Your money is in! RM${rm(sen)} has been reloaded to your Touch 'n Go "
    'eWallet balance.',
    title: 'Reload successful',
  );

  /// A Grab ride paid with GrabPay.
  static SampleNotice grabRide(int sen) => SampleNotice(
    SampleApps.grab,
    'Your Grab ride is complete. RM ${rm(sen)} charged to your GrabPay '
    'Wallet.',
    title: 'Thanks for riding with Grab',
  );

  /// GrabPay payment (GrabFood, GrabMart or a shop).
  static SampleNotice grabPay(int sen, String shop) => SampleNotice(
    SampleApps.grab,
    'Payment of RM ${rm(sen)} to $shop was successful.',
    title: 'GrabPay',
  );
}

/// Where the person eats, shops and pays, as the notifications print them.
abstract final class SampleShops {
  // Mamak and hawker.
  static const nasiKandar = 'RESTORAN NASI KANDAR PELITA';
  static const mamakSunway = 'RESTORAN MAMAK SUNWAY';
  static const alHijrah = 'RESTORAN AL-HIJRAH SS15';
  static const mamaks = [nasiKandar, mamakSunway, alHijrah];

  // Campus and malls.
  static const monashCafe = 'MONASH CAFETERIA';
  static const foodCourt = 'SUNWAY PYRAMID FOOD COURT';
  static const tealive = 'TEALIVE SUNWAY PYRAMID';
  static const zus = 'ZUS COFFEE SUNWAY GEO';
  static const chagee = 'CHAGEE SUNWAY PYRAMID';
  static const mcd = "MCDONALD'S SUNWAY MENTARI";
  static const kfc = 'KFC BANDAR SUNWAY';
  static const sushiKing = 'SUSHI KING SUNWAY PYRAMID';
  static const marinis = "MARINI'S ON 57";
  static const nandos = "NANDO'S SUNWAY PYRAMID";
  static const grabFood = 'GrabFood';
  static const foodpanda = 'FOODPANDA MALAYSIA';

  // Groceries and convenience.
  static const kkMart = 'KK SUPER MART - SUNWAY MENTARI';
  static const speedmart = '99 SPEEDMART BANDAR SUNWAY';
  static const myNews = 'MYNEWS SUNWAY PYRAMID';
  static const jayaGrocer = 'JAYA GROCER SUNWAY PYRAMID';
  static const lotuss = "LOTUS'S KINRARA";
  static const aeonBig = 'AEON BIG SUBANG JAYA';
  static const bigShops = [jayaGrocer, lotuss, aeonBig];

  // Bills and subscriptions.
  static const celcomDigi = 'CELCOMDIGI POSTPAID';
  static const spotify = 'SPOTIFY';

  // Shopping.
  static const shopee = 'SHOPEE MALAYSIA';
  static const lazada = 'LAZADA MY';
  static const uniqlo = 'UNIQLO SUNWAY PYRAMID';
  static const watsons = 'WATSONS SUNWAY PYRAMID';
  static const guardian = 'GUARDIAN SUNWAY MENTARI';
  static const popular = 'POPULAR BOOKSTORE SUNWAY PYRAMID';
}
