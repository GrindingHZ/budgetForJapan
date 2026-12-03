import 'package:bolui/core/utils/amount_input.dart';
import 'package:bolui/core/widgets/ui/big_amount.dart';
import 'package:bolui/core/widgets/ui/number_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

class _Entry extends StatefulWidget {
  const _Entry({this.allowDecimal = true});

  final bool allowDecimal;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  String text = '';

  @override
  Widget build(BuildContext context) => Column(
    children: [
      BigAmount(amount: text, currency: 'RM'),
      NumberPad(
        allowDecimal: widget.allowDecimal,
        onKey: (k) => setState(() => text = AmountInput.press(text, k)),
      ),
    ],
  );
}

Future<void> _type(WidgetTester tester, String keys) async {
  for (final k in keys.split('')) {
    await tester.tap(
      find.byKey(Key('numpad-${k == '<' ? AmountInput.backspace : k}')),
    );
    await tester.pump();
  }
}

String _shown(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('big-amount-number'))).data!;

void main() {
  group('BigAmount.format', () {
    test('groups the whole part and keeps what was typed after the point', () {
      expect(BigAmount.format(''), '0');
      expect(BigAmount.format('5'), '5');
      expect(BigAmount.format('1234'), '1,234');
      expect(BigAmount.format('123456789'), '123,456,789');
      expect(BigAmount.format('1234.'), '1,234.');
      expect(BigAmount.format('1234.5'), '1,234.5');
      expect(BigAmount.format('0.05'), '0.05');
      expect(BigAmount.format('.5'), '0.5');
    });
  });

  testWidgets('BigAmount shows a muted 0 when empty, the currency first', (
    tester,
  ) async {
    await pumpUi(tester, const BigAmount(amount: '', currency: 'RM'));
    expect(_shown(tester), '0');
    expect(find.text('RM'), findsOneWidget);
    expect(find.bySemanticsLabel('RM 0'), findsOneWidget);
    // "RM 12.50" like every other amount: the currency left of the number.
    expect(
      tester.getCenter(find.text('RM')).dx,
      lessThan(tester.getCenter(find.text('0')).dx),
    );
  });

  testWidgets('the pad follows the amount rules', (tester) async {
    await pumpUi(tester, const _Entry());

    await _type(tester, '0012');
    expect(_shown(tester), '12');

    await _type(tester, '34.5.67');
    expect(_shown(tester), '1,234.56');

    await _type(tester, '<<<');
    expect(_shown(tester), '1,234');

    await _type(tester, '<<<<');
    expect(_shown(tester), '0');

    await _type(tester, '.5');
    expect(_shown(tester), '0.5');

    await _type(
      tester,
      '<<<'
      '9999999999',
    );
    expect(_shown(tester), '999,999,999');
  });

  testWidgets('allowDecimal false hides the point key', (tester) async {
    await pumpUi(tester, const _Entry(allowDecimal: false));
    expect(find.byKey(const Key('numpad-.')), findsNothing);
    expect(find.byKey(const Key('numpad-0')), findsOneWidget);
  });
}
