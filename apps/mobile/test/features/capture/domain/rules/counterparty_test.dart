import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_classifier.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_key.dart';
import 'package:bolui/features/capture/domain/rules/own_transfer.dart';
import 'package:bolui/features/capture/domain/rules/payment_rules.dart';

void main() {
  group('CounterpartyKey (BR-KEY-01)', () {
    test('TC-SUG-19 key normalisation', () {
      expect(CounterpartyKey.of('JAYA GROCER - PUBLIKA'), 'jaya grocer');
      expect(CounterpartyKey.of('Jaya Grocer'), 'jaya grocer');
      expect(CounterpartyKey.of('CONTOH SDN. BHD.'), 'contoh');
    });

    test('accents go, & stays, other punctuation becomes spaces', () {
      expect(CounterpartyKey.of('Café Sdn. Bhd'), 'cafe');
      expect(CounterpartyKey.of('A&W'), 'a&w');
      expect(CounterpartyKey.of("MCDONALD'S"), 'mcdonald s');
      expect(CounterpartyKey.of('KEDAI.RUNCIT,AMAN'), 'kedai runcit aman');
    });

    test('branch names after " - ", " @ ", " | " or "(" are cut', () {
      expect(CounterpartyKey.of('ZUS COFFEE @ KLCC'), 'zus coffee');
      expect(CounterpartyKey.of('ZUS COFFEE | KLCC'), 'zus coffee');
      expect(CounterpartyKey.of('A&W (Publika)'), 'a&w');
      // A dash with no spaces is part of the name.
      expect(CounterpartyKey.of('GRAB-EC'), 'grab ec');
    });

    test('legal endings go: sdn bhd, s/b, bhd, berhad, plt', () {
      expect(CounterpartyKey.of('MYDIN S/B'), 'mydin');
      expect(CounterpartyKey.of('TESCO STORES BHD'), 'tesco stores');
      expect(CounterpartyKey.of('MAXIS BERHAD'), 'maxis');
      expect(CounterpartyKey.of('KOPI KITA PLT'), 'kopi kita');
      expect(CounterpartyKey.of('CONTOH SDN BHD'), 'contoh');
    });

    test('spaces collapse; null and blank give the empty key', () {
      expect(CounterpartyKey.of('  ALI    BIN   ABU  '), 'ali bin abu');
      expect(CounterpartyKey.of(null), '');
      expect(CounterpartyKey.of('   '), '');
    });
  });

  group('CounterpartyClassifier (BR-KEY-02)', () {
    test('TC-SUG-20 business, person, unknown, override wins', () {
      expect(
        CounterpartyClassifier.classify(rawName: 'RESTORAN X'),
        CounterpartyClass.business,
      );
      expect(
        CounterpartyClassifier.classify(rawName: 'SITI BINTI ALI'),
        CounterpartyClass.person,
      );
      expect(
        CounterpartyClassifier.classify(rawName: 'AH SENG'),
        CounterpartyClass.unknown,
      );
      expect(
        CounterpartyClassifier.classify(
          rawName: 'AH SENG',
          override: CounterpartyClass.business,
        ),
        CounterpartyClass.business,
      );
      expect(
        CounterpartyClassifier.classify(
          rawName: 'RESTORAN X',
          kind: RuleKind.business,
          override: CounterpartyClass.person,
        ),
        CounterpartyClass.person,
      );
    });

    test("the exact rule's kind comes before the words", () {
      expect(
        CounterpartyClassifier.classify(
          rawName: 'SITI BINTI ALI',
          kind: RuleKind.business,
        ),
        CounterpartyClass.business,
      );
      expect(
        CounterpartyClassifier.classify(
          rawName: 'KEDAI SITI',
          kind: RuleKind.person,
        ),
        CounterpartyClass.person,
      );
    });

    test(
      'merchant payment: business unless a personal-name marker (ADR 0017)',
      () {
        expect(
          CounterpartyClassifier.classify(
            rawName: 'ZUS COFFEE',
            kind: RuleKind.merchantPayment,
          ),
          CounterpartyClass.business,
        );
        expect(
          CounterpartyClassifier.classify(
            rawName: 'ALI BIN ABU',
            kind: RuleKind.merchantPayment,
          ),
          CounterpartyClass.person,
        );
      },
    );

    test('E2E-02: TnG "paid to ZUS COFFEE" reads a merchant payment', () {
      final m =
          PaymentRules.match(
                'my.com.tngdigital.ewallet',
                'You have paid RM6.90 to ZUS COFFEE.',
              )
              as Matched;
      expect(m.kind, RuleKind.merchantPayment);
      expect(
        CounterpartyClassifier.classify(
          rawName: m.expense.merchant,
          kind: m.kind,
        ),
        CounterpartyClass.business,
      );
    });

    test('words match whole words in any case', () {
      expect(
        CounterpartyClassifier.classify(rawName: 'Zus Coffee Sdn. Bhd.'),
        CounterpartyClass.business,
      );
      expect(
        CounterpartyClassifier.classify(rawName: 'kumar a/l muthu'),
        CounterpartyClass.person,
      );
      // "BINTANG" holds "BIN" but is not the word BIN.
      expect(
        CounterpartyClassifier.classify(rawName: 'BINTANG JAYA'),
        CounterpartyClass.unknown,
      );
      // "MARTIN" holds "MART".
      expect(
        CounterpartyClassifier.classify(rawName: 'MARTIN LEE'),
        CounterpartyClass.unknown,
      );
    });

    test('a business word wins over a person marker', () {
      expect(
        CounterpartyClassifier.classify(rawName: 'KEDAI ALI BIN ABU'),
        CounterpartyClass.business,
      );
    });

    test('no name is unknown', () {
      expect(CounterpartyClassifier.classify(), CounterpartyClass.unknown);
    });
  });

  group('own transfer (BR-OWN-01)', () {
    test('a top-up text is an own transfer', () {
      expect(
        isOwnTransfer(
          text: 'RM20.00 has been reloaded to your eWallet balance.',
          counterpartyKey: '',
          myAccountKeys: const {},
        ),
        isTrue,
      );
    });

    test('a counterparty key in My accounts is an own transfer', () {
      expect(
        isOwnTransfer(
          text: "You've transferred RM 50.00 to AHMAD BIN ALI",
          counterpartyKey: 'ahmad bin ali',
          myAccountKeys: const {'ahmad bin ali'},
        ),
        isTrue,
      );
      expect(
        isOwnTransfer(
          text: "You've transferred RM 50.00 to SITI",
          counterpartyKey: 'siti',
          myAccountKeys: const {'ahmad bin ali'},
        ),
        isFalse,
      );
    });

    test('the empty key never matches My accounts', () {
      expect(
        isOwnTransfer(
          text: 'RM 5.00',
          counterpartyKey: '',
          myAccountKeys: {''},
        ),
        isFalse,
      );
    });
  });
}
