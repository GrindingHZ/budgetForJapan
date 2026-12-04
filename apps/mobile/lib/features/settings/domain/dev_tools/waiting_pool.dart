import 'dart:math';

import 'sample_notifications.dart';

typedef _T = SampleTexts;
typedef _S = SampleShops;

/// "Add 3–5 waiting payments" (Developer options): 100 notifications the
/// sample person could get on any day, as MAE, TNG eWallet and Grab write
/// them. Each one goes through the real capture path and becomes a card in
/// Check payments.
abstract final class WaitingPool {
  static const minPick = 3;
  static const maxPick = 5;

  static final List<SampleNotice> all = List.unmodifiable([
    // Grab rides around Sunway, Subang and PJ.
    for (final sen in [700, 850, 1100, 1280, 1400, 1650, 1900, 2300])
      _T.grabRide(sen),
    // GrabFood.
    for (final sen in [1890, 2340, 2650, 3120]) _T.grabPay(sen, 'GrabFood'),
    // Paying friends back, and friends paying back.
    for (final (i, f) in SampleFriends.all.indexed) ...[
      _T.maeTransfer([1850, 2400, 1200, 3260, 1550][i], f, 'DINNER'),
      _T.tngTransfer([920, 1600, 2100, 850, 2750][i], f),
      _T.maeReceived([3210, 1500, 2780, 1140, 4050][i], f, 'SUSHI'),
      _T.tngReceived([1300, 2260, 980, 1950, 1700][i], f),
    ],
    // Mamak.
    for (final (sen, shop) in [
      (650, _S.nasiKandar),
      (1120, _S.nasiKandar),
      (1480, _S.nasiKandar),
      (580, _S.mamakSunway),
      (930, _S.mamakSunway),
      (1340, _S.mamakSunway),
      (760, _S.alHijrah),
      (1210, _S.alHijrah),
    ])
      _T.maeQr(sen, shop),
    // Groceries and convenience.
    for (final sen in [450, 790, 1260]) _T.maeCard(sen, _S.kkMart),
    for (final sen in [380, 1120, 1690]) _T.tngPaid(sen, _S.kkMart),
    for (final sen in [1590, 2240, 3170]) _T.maeCard(sen, _S.speedmart),
    for (final sen in [520, 860, 1150]) _T.tngPaid(sen, _S.myNews),
    _T.maeCard(6735, _S.jayaGrocer),
    _T.maeCard(8920, _S.lotuss),
    _T.maeCard(10455, _S.aeonBig),
    // Coffee and bubble tea.
    for (final sen in [890, 1090, 1290, 1190]) _T.tngPaid(sen, _S.tealive),
    for (final sen in [990, 1190, 1390, 1290]) _T.tngPaid(sen, _S.zus),
    for (final sen in [1390, 1590, 1790]) _T.tngPaid(sen, _S.chagee),
    // Campus, food court and fast food.
    for (final sen in [650, 850, 1050, 1200]) _T.tngPaid(sen, _S.monashCafe),
    for (final sen in [1150, 1380, 1590]) _T.maeQr(sen, _S.foodCourt),
    for (final sen in [1495, 2130]) _T.maeCard(sen, _S.mcd),
    _T.maeCard(1690, _S.kfc),
    for (final sen in [3280, 4560]) _T.maeCard(sen, _S.sushiKing),
    for (final sen in [1870, 2540, 2990]) _T.maeCard(sen, _S.foodpanda),
    // Bills.
    _T.maeTransfer(60000, SampleParties.landlord, 'ROOM RENT'),
    _T.maeCard(5300, _S.celcomDigi),
    _T.maeCard(1190, _S.spotify),
    // Shopping.
    for (final sen in [2390, 4870, 6550]) _T.maeCard(sen, _S.shopee),
    for (final sen in [1999, 5430]) _T.maeCard(sen, _S.lazada),
    for (final sen in [1590, 3270]) _T.tngPaid(sen, _S.watsons),
    for (final sen in [1240, 2860]) _T.tngPaid(sen, _S.guardian),
    _T.maeCard(7990, _S.uniqlo),
    _T.maeCard(3450, _S.popular),
    // Money moving in and out.
    _T.tngReload(5000),
    _T.tngReload(10000),
    _T.maeReceived(400000, SampleParties.employer, 'SALARY'),
    _T.maeReceived(85000, SampleParties.sideIncome, 'INV'),
    _T.maeTransfer(60000, SampleParties.savings, 'SAVINGS'),
  ]);

  /// How many to add this time: [minPick] to [maxPick].
  static int count(Random random) =>
      minPick + random.nextInt(maxPick - minPick + 1);

  /// The whole pool in random order: the first [count] are the picks, the
  /// rest are spares for any the duplicate checks turn away.
  static List<SampleNotice> shuffled(Random random) =>
      [...all]..shuffle(random);

  /// [count] different notifications, in random order.
  static List<SampleNotice> pick(Random random) =>
      shuffled(random).take(count(random)).toList();
}
