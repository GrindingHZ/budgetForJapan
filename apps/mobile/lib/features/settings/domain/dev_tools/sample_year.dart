import 'dart:math';

import '../../../../core/utils/ids.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../capture/domain/entities/waiting_payment.dart'
    show paymentTypeOf;
import '../../../capture/domain/rules/counterparty_classifier.dart';
import '../../../capture/domain/rules/counterparty_key.dart';
import '../../../capture/domain/rules/payment_rules.dart';
import '../../../capture/domain/usecases/build_capture_input.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';
import 'sample_notifications.dart';

/// One planned payment of the sample year, before it becomes a [Payment].
/// A [notice] payment is read by the capture rules like a real notification;
/// without one it is a manual entry named [manualName].
class _Draft {
  _Draft(
    this.sen,
    this.categoryId,
    this.wall, {
    this.notice,
    this.manualName,
    this.note,
    this.scalable = false,
  });

  int sen;
  final String? categoryId;

  /// The MYT wall time (UTC fields read as MYT).
  final DateTime wall;
  final SampleNotice? notice;
  final String? manualName;
  final String? note;

  /// A solo meal: its amount is scaled so the month's food lands on target.
  final bool scalable;
}

/// A seeded random source with the helpers the sample data needs.
class _Dice {
  _Dice(int seed) : _r = Random(seed);

  final Random _r;

  bool chance(double p) => _r.nextDouble() < p;

  /// A whole number from [min] to [max], both included.
  int between(int min, int max) => min + _r.nextInt(max - min + 1);

  /// Sen from [min] to [max] in steps of [step] sen (10 = prices like 12.30).
  int sen(int min, int max, {int step = 10}) =>
      between(min ~/ step, max ~/ step) * step;

  T pick<T>(List<T> items) => items[_r.nextInt(items.length)];

  List<T> some<T>(List<T> items, int count) =>
      ([...items]..shuffle(_r)).take(count).toList();
}

/// "Fill 2026 with sample data" (Developer options): a believable year of
/// saved payments for a Monash University Malaysia student who rents a room
/// in Bandar Sunway, from 1 January 2026 up to now, never later.
///
/// Each month: RM 4,000 salary from Upshot Cards on the 25th, RM 500–1,500
/// from GreenSHeart Sdn Bhd in some months, RM 600 room rent (Wi-Fi
/// included), CelcomDigi postpaid, Spotify, a savings transfer, about
/// RM 1,200 of food (mamak, campus, Sunway Pyramid, bubble tea, GrabFood),
/// groceries, Grab rides and the BRT, some shopping, TNG reloads (own
/// transfers), and meals split with five friends who pay their share back a
/// few hours or days later (Refunds), or whom the user pays back.
///
/// Deterministic: a fixed seed, and each month draws from its own seeded
/// source, so the same month always holds the same payments whenever the
/// button is pressed. Each payment carries a dedup key starting with
/// [dedupPrefix], which tells the generated set apart.
class SampleYear {
  SampleYear({this.seed = defaultSeed});

  static const defaultSeed = 2026;
  static const year = 2026;
  static const dedupPrefix = 'sample-2026:';

  /// Food per month, in sen, before the solo meals are scaled to it.
  static const foodTargetMin = 110000;
  static const foodTargetMax = 130000;

  final int seed;

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  /// The payments from 1 January 2026 (MYT), or [fromMs] if later, up to
  /// [nowMs], oldest first. A payment's key comes from its place in its whole
  /// month, so any range gives the same key for the same payment.
  List<Payment> generate({
    required int nowMs,
    required IdGenerator ids,
    int? fromMs,
  }) {
    final yearStart = Myt.instant(year, 1, 1).millisecondsSinceEpoch;
    final start = fromMs == null || fromMs < yearStart ? yearStart : fromMs;
    final out = <(int, String, _Draft)>[];
    for (var month = 1; month <= 12; month++) {
      if (Myt.instant(year, month, 1).millisecondsSinceEpoch > nowMs) break;
      final drafts = _month(month);
      for (final (i, d) in drafts.indexed) {
        final at = _ms(d.wall);
        if (at < start || at > nowMs) continue;
        out.add((at, '$dedupPrefix$month-$i', d));
      }
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return [
      for (final (at, key, d) in out)
        _toPayment(d, id: ids.newId(), paidAt: at, dedupKey: key, nowMs: nowMs),
    ];
  }

  static int _ms(DateTime wall) =>
      wall.subtract(Myt.offset).millisecondsSinceEpoch;

  Payment _toPayment(
    _Draft d, {
    required String id,
    required int paidAt,
    required String dedupKey,
    required int nowMs,
  }) {
    final notice = d.notice;
    if (notice == null) {
      final name = d.manualName!;
      final key = CounterpartyKey.of(name);
      return Payment(
        id: id,
        amount: SampleTexts.money(d.sen),
        type: PaymentType.spent,
        counterpartyName: name,
        counterpartyKey: key,
        counterpartyClass: CounterpartyClassifier.classify(rawName: name),
        categoryId: d.categoryId,
        note: d.note,
        paidAt: paidAt,
        source: PaymentSource.manual,
        dedupKey: dedupKey,
        edited: true,
        createdAt: nowMs,
        updatedAt: nowMs,
      );
    }
    // Read like a captured notification (BR-KEY-01/02, BR-OWN-01).
    final match =
        PaymentRules.match(notice.packageName, notice.text, title: notice.title)
            as Matched;
    final input = buildCaptureInput(
      match: match,
      rawText: notice.text,
      sourcePackage: notice.packageName,
      postTime: paidAt,
      notificationKey: null,
      overrideFor: (_) => null,
      myAccountKeys: const {},
      signedIn: false,
      title: notice.title,
    );
    return Payment(
      id: id,
      amount: Money.round(match.expense.amount),
      type: paymentTypeOf(match.expense.transactionType),
      ownTransfer: input.ownTransfer,
      counterpartyName: match.expense.merchant ?? '',
      counterpartyKey: input.counterpartyKey,
      counterpartyClass: input.counterpartyClass,
      categoryId: d.categoryId,
      note: d.note,
      paidAt: paidAt,
      source: PaymentSource.notification,
      sourcePackage: notice.packageName,
      rawNotificationText: notice.text,
      dedupKey: dedupKey,
      captureFormat: input.format,
      createdAt: nowMs,
      updatedAt: nowMs,
    );
  }

  // ------------------------------------------------------------------ month

  List<_Draft> _month(int month) {
    final dice = _Dice(seed * 100 + month);
    final days = DateTime.utc(year, month + 1, 0).day;
    final mon = _months[month - 1];
    DateTime at(int day, int fromHour, int toHour) => DateTime.utc(
      year,
      month,
      day,
      dice.between(fromHour, toHour - 1),
      dice.between(0, 59),
      dice.between(0, 59),
    );

    final out = <_Draft>[];

    // Income: salary on the 25th; the side job pays in some months.
    out.add(
      _Draft(
        400000,
        'income',
        at(25, 9, 11),
        notice: SampleTexts.maeReceived(
          400000,
          SampleParties.employer,
          'SALARY $mon',
        ),
      ),
    );
    final sideJob = dice.chance(0.55);
    if (sideJob) {
      final sen = dice.between(10, 30) * 5000;
      out.add(
        _Draft(
          sen,
          'income',
          at(dice.between(5, 20), 10, 17),
          notice: SampleTexts.maeReceived(
            sen,
            SampleParties.sideIncome,
            'INV $mon',
          ),
        ),
      );
    }

    // Bills: rent (Wi-Fi included), phone, and Spotify (Shopping, a Want).
    out
      ..add(
        _Draft(
          60000,
          'bills',
          at(1, 9, 12),
          notice: SampleTexts.maeTransfer(
            60000,
            SampleParties.landlord,
            'ROOM RENT $mon',
          ),
          note: 'Room rent',
        ),
      )
      ..add(_phoneBill(dice.sen(4800, 5800, step: 1), at(8, 8, 10)))
      ..add(
        _Draft(
          1190,
          'shopping',
          at(15, 3, 5),
          notice: SampleTexts.maeCard(1190, SampleShops.spotify),
        ),
      );

    // Savings, the day after payday; more when the side job paid.
    final save = sideJob ? 90000 : 60000;
    out.add(
      _Draft(
        save,
        'savings',
        at(26, 9, 12),
        notice: SampleTexts.maeTransfer(
          save,
          SampleParties.savings,
          'SAVINGS $mon',
        ),
      ),
    );

    // TNG reloads: own transfers, not spending.
    for (var i = 0, n = dice.between(1, 2); i < n; i++) {
      final sen = dice.pick([3000, 5000, 5000, 10000]);
      out.add(
        _Draft(
          sen,
          null,
          at(dice.between(1, days), 8, 22),
          notice: SampleTexts.tngReload(sen),
        ),
      );
    }

    _groceries(out, dice, days, at);
    _transport(out, dice, days, at);
    _shopping(out, dice, month, days, at);
    final social = _friends(out, dice, days, at);
    _food(
      out,
      dice,
      month,
      at,
      foodTarget: dice.between(1100, 1300) * 100 - social,
    );
    return out;
  }

  void _groceries(
    List<_Draft> out,
    _Dice dice,
    int days,
    DateTime Function(int, int, int) at,
  ) {
    for (var i = 0, n = dice.between(6, 9); i < n; i++) {
      final sen = dice.sen(350, 1800);
      out.add(
        _Draft(
          sen,
          'groceries',
          at(dice.between(1, days), 10, 23),
          notice: dice.chance(0.5)
              ? SampleTexts.maeCard(sen, SampleShops.kkMart)
              : SampleTexts.tngPaid(sen, SampleShops.kkMart),
        ),
      );
    }
    for (var i = 0, n = dice.between(2, 3); i < n; i++) {
      final sen = dice.sen(1200, 3500);
      out.add(
        _Draft(
          sen,
          'groceries',
          at(dice.between(1, days), 11, 21),
          notice: SampleTexts.maeCard(sen, SampleShops.speedmart),
        ),
      );
    }
    for (var i = 0, n = dice.between(2, 4); i < n; i++) {
      final sen = dice.sen(400, 1200);
      out.add(
        _Draft(
          sen,
          'groceries',
          at(dice.between(1, days), 8, 22),
          notice: SampleTexts.tngPaid(sen, SampleShops.myNews),
        ),
      );
    }
    final big = dice.sen(4500, 11000, step: 1);
    out.add(
      _Draft(
        big,
        'groceries',
        at(dice.between(1, days), 11, 20),
        notice: SampleTexts.maeCard(big, dice.pick(SampleShops.bigShops)),
      ),
    );
  }

  void _transport(
    List<_Draft> out,
    _Dice dice,
    int days,
    DateTime Function(int, int, int) at,
  ) {
    for (var i = 0, n = dice.between(6, 10); i < n; i++) {
      final late = dice.chance(0.3);
      final sen = late ? dice.sen(1500, 2500) : dice.sen(600, 1600);
      out.add(
        _Draft(
          sen,
          'transport',
          at(dice.between(1, days), late ? 22 : 8, late ? 24 : 21),
          notice: SampleTexts.grabRide(sen),
        ),
      );
    }
    for (var i = 0, n = dice.between(2, 4); i < n; i++) {
      final sen = dice.pick([120, 160, 210, 250]);
      out.add(
        _Draft(
          sen,
          'transport',
          at(dice.between(1, days), 8, 19),
          manualName: 'BRT Sunway Line',
        ),
      );
    }
  }

  void _shopping(
    List<_Draft> out,
    _Dice dice,
    int month,
    int days,
    DateTime Function(int, int, int) at,
  ) {
    void add(int sen, SampleNotice notice) => out.add(
      _Draft(
        sen,
        'shopping',
        at(dice.between(1, days), 10, 23),
        notice: notice,
      ),
    );
    for (var i = 0, n = dice.between(1, 2); i < n; i++) {
      final sen = dice.sen(1500, 8500, step: 1);
      add(sen, SampleTexts.maeCard(sen, SampleShops.shopee));
    }
    if (dice.chance(0.5)) {
      final sen = dice.sen(1200, 7000, step: 1);
      add(sen, SampleTexts.maeCard(sen, SampleShops.lazada));
    }
    if (dice.chance(0.6)) {
      final sen = dice.sen(900, 4500);
      add(sen, SampleTexts.tngPaid(sen, SampleShops.watsons));
    }
    if (dice.chance(0.4)) {
      final sen = dice.sen(800, 3500);
      add(sen, SampleTexts.tngPaid(sen, SampleShops.guardian));
    }
    if (dice.chance(0.25)) {
      final sen = dice.pick([4990, 5990, 7990, 9990, 14990]);
      add(sen, SampleTexts.maeCard(sen, SampleShops.uniqlo));
    }
    // Books and stationery at the start of each semester.
    if ({2, 3, 7, 8}.contains(month) && dice.chance(0.7)) {
      final sen = dice.sen(1200, 6000);
      add(sen, SampleTexts.maeCard(sen, SampleShops.popular));
    }
  }

  /// Meals and rides with friends. The user pays the bill (Food or
  /// Transport) and each friend pays their share back by DuitNow or TNG a
  /// few hours to two days later (Refunds); sometimes the user pays a friend
  /// back (Food). Returns the sen the friends' meals add to Food.
  int _friends(
    List<_Draft> out,
    _Dice dice,
    int days,
    DateTime Function(int, int, int) at,
  ) {
    var food = 0;

    void payBack(String friend, int share, DateTime after, String ref) {
      final wall = after.add(
        Duration(
          minutes: dice.between(60, 48 * 60),
          seconds: dice.between(0, 59),
        ),
      );
      out.add(
        _Draft(
          share,
          'refund',
          wall,
          notice: dice.chance(0.5)
              ? SampleTexts.maeReceived(share, friend, ref)
              : SampleTexts.tngReceived(share, friend),
        ),
      );
    }

    // Group meals the user paid for.
    for (var i = 0, n = dice.between(1, 2); i < n; i++) {
      final (shop, perHead, ref) = dice.pick(const [
        (SampleShops.sushiKing, (2800, 4200), 'SUSHI'),
        (SampleShops.nandos, (3500, 5000), 'NANDOS'),
        (SampleShops.nasiKandar, (1000, 1600), 'MAMAK'),
        (SampleShops.foodCourt, (1200, 1800), 'LUNCH'),
      ]);
      final friends = dice.some(SampleFriends.all, dice.between(1, 3));
      final bill =
          dice.sen(perHead.$1, perHead.$2, step: 1) * (friends.length + 1);
      final wall = at(dice.between(1, days), 19, 22);
      out.add(
        _Draft(bill, 'food', wall, notice: SampleTexts.maeCard(bill, shop)),
      );
      food += bill;
      final share = _share(bill, friends.length + 1);
      for (final f in friends) {
        payBack(f, share, wall, ref);
      }
    }

    // A special dinner every few months.
    if (dice.chance(0.12)) {
      final friends = dice.some(SampleFriends.all, 1);
      final bill = dice.sen(30000, 42000, step: 1);
      final wall = at(dice.between(1, days), 19, 21);
      out.add(
        _Draft(
          bill,
          'food',
          wall,
          notice: SampleTexts.maeCard(bill, SampleShops.marinis),
        ),
      );
      food += bill;
      final share = _share(bill, 2);
      for (final f in friends) {
        payBack(f, share, wall, 'MARINIS');
      }
    }

    // A late Grab home, split.
    final friends = dice.some(SampleFriends.all, dice.between(1, 2));
    final fare = dice.sen(1800, 2800);
    final ride = at(dice.between(1, days), 22, 24);
    out.add(
      _Draft(fare, 'transport', ride, notice: SampleTexts.grabRide(fare)),
    );
    for (final f in friends) {
      payBack(f, _share(fare, friends.length + 1), ride, 'GRAB');
    }

    // Someone else paid: the user pays their share back.
    for (var i = 0, n = dice.between(1, 2); i < n; i++) {
      final friend = dice.pick(SampleFriends.all);
      final sen = dice.sen(1200, 4000);
      out.add(
        _Draft(
          sen,
          'food',
          at(dice.between(1, days), 12, 23),
          notice: dice.chance(0.5)
              ? SampleTexts.maeTransfer(sen, friend, 'DINNER')
              : SampleTexts.tngTransfer(sen, friend),
        ),
      );
      food += sen;
    }
    return food;
  }

  /// CelcomDigi postpaid, charged to the debit card.
  static _Draft _phoneBill(int sen, DateTime wall) => _Draft(
    sen,
    'bills',
    wall,
    notice: SampleTexts.maeCard(sen, SampleShops.celcomDigi),
  );

  /// A friend's share, rounded up to 10 sen as people do.
  static int _share(int bill, int people) => ((bill / people) / 10).ceil() * 10;

  /// Solo meals day by day, then scaled so the month's food (with the
  /// friends' meals) lands on the target. Weekends cost a bit more.
  void _food(
    List<_Draft> out,
    _Dice dice,
    int month,
    DateTime Function(int, int, int) at, {
    required int foodTarget,
  }) {
    final meals = <_Draft>[];
    void meal(
      int day,
      int from,
      int to,
      int sen,
      SampleNotice? notice, {
      String? cash,
    }) => meals.add(
      _Draft(
        sen,
        'food',
        at(day, from, to),
        notice: notice,
        manualName: cash,
        scalable: true,
      ),
    );

    final days = DateTime.utc(year, month + 1, 0).day;
    for (var day = 1; day <= days; day++) {
      final weekend = DateTime.utc(year, month, day).weekday >= 6;
      final up = weekend ? 1.15 : 1.0;
      int sen(int min, int max) => (dice.sen(min, max) * up / 10).round() * 10;

      if (dice.chance(0.55)) {
        switch (dice.between(0, 3)) {
          case 0:
            meal(day, 7, 10, sen(450, 800), null, cash: 'Nasi lemak stall');
          case 1:
            final s = sen(450, 800);
            meal(
              day,
              7,
              10,
              s,
              SampleTexts.maeQr(s, dice.pick(SampleShops.mamaks)),
            );
          case 2 when !weekend:
            final s = sen(500, 900);
            meal(day, 8, 10, s, SampleTexts.tngPaid(s, SampleShops.monashCafe));
          default:
            final s = sen(900, 1400);
            meal(day, 7, 10, s, SampleTexts.tngPaid(s, SampleShops.zus));
        }
      }

      if (dice.chance(0.9)) {
        if (!weekend) {
          switch (dice.between(0, 2)) {
            case 0:
              final s = sen(800, 1300);
              meal(
                day,
                12,
                14,
                s,
                SampleTexts.tngPaid(s, SampleShops.monashCafe),
              );
            case 1:
              final s = sen(900, 1500);
              meal(
                day,
                12,
                14,
                s,
                SampleTexts.maeQr(s, dice.pick(SampleShops.mamaks)),
              );
            default:
              final s = sen(1000, 1600);
              meal(day, 12, 14, s, SampleTexts.maeQr(s, SampleShops.foodCourt));
          }
        } else {
          switch (dice.between(0, 2)) {
            case 0:
              final s = sen(1100, 1700);
              meal(day, 12, 15, s, SampleTexts.maeQr(s, SampleShops.foodCourt));
            case 1:
              final s = sen(1300, 2200);
              meal(day, 12, 15, s, SampleTexts.maeCard(s, SampleShops.mcd));
            default:
              final s = sen(1400, 2500);
              meal(day, 12, 15, s, SampleTexts.maeCard(s, SampleShops.kfc));
          }
        }
      }

      if (dice.chance(0.35)) {
        final (shop, min, max) = dice.pick(const [
          (SampleShops.tealive, 800, 1300),
          (SampleShops.zus, 900, 1400),
          (SampleShops.chagee, 1300, 1900),
        ]);
        final s = sen(min, max);
        meal(day, 15, 18, s, SampleTexts.tngPaid(s, shop));
      }

      if (dice.chance(0.85)) {
        switch (dice.between(0, weekend ? 4 : 3)) {
          case 0:
            final s = sen(1000, 1800);
            meal(
              day,
              18,
              22,
              s,
              SampleTexts.maeQr(s, dice.pick(SampleShops.mamaks)),
            );
          case 1:
            final s = sen(1800, 3500);
            meal(day, 18, 22, s, SampleTexts.grabPay(s, SampleShops.grabFood));
          case 2:
            final s = sen(1600, 3000);
            meal(day, 18, 22, s, SampleTexts.maeCard(s, SampleShops.foodpanda));
          case 3:
            final s = sen(1100, 1700);
            meal(day, 18, 21, s, SampleTexts.maeQr(s, SampleShops.foodCourt));
          default:
            final s = sen(2500, 4500);
            meal(day, 18, 21, s, SampleTexts.maeCard(s, SampleShops.sushiKing));
        }
      }
    }

    final total = meals.fold<int>(0, (s, m) => s + m.sen);
    final factor = total == 0 ? 1.0 : (foodTarget / total).clamp(0.6, 1.3);
    for (final m in meals) {
      final scaled = max(300, (m.sen * factor / 10).round() * 10);
      out.add(_rewrite(m, scaled));
    }
  }

  /// [m] at [sen], with its notification text saying the new amount.
  static _Draft _rewrite(_Draft m, int sen) {
    final n = m.notice;
    return _Draft(
      sen,
      m.categoryId,
      m.wall,
      notice: n == null
          ? null
          : SampleNotice(
              n.packageName,
              n.text.replaceFirst(SampleTexts.rm(m.sen), SampleTexts.rm(sen)),
              title: n.title,
            ),
      manualName: m.manualName,
      note: m.note,
    );
  }
}
