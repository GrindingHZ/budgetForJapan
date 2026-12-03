import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/domain/rules/name_mask.dart';

void main() {
  group('NameMask (BR-AIX-02)', () {
    test('the TNG transfer: the holder\'s side becomes [ME]', () {
      final mask = NameMask(['ZEIN HENSON']);
      expect(
        mask.apply('RM 0.10 received from TANING MARIO for ZEIN HENSON'),
        'RM 0.10 received from TANING MARIO for [ME]',
      );
    });

    test('any case, any spacing and the reversed order', () {
      final mask = NameMask(['Zein Henson']);
      expect(mask.apply('to zein   henson.'), 'to [ME].');
      expect(mask.apply('from HENSON ZEIN today'), 'from [ME] today');
      expect(mask.apply('Henson\nZein'), '[ME]');
    });

    test('whole words only: a longer word is not touched', () {
      final mask = NameMask(['ALI']);
      expect(mask.apply('Paid ALIBABA and ALI.'), 'Paid ALIBABA and [ME].');
      expect(mask.apply('ALI2 and 2ALI'), 'ALI2 and 2ALI');
    });

    test('three-word names: as written, reversed and last name first', () {
      final mask = NameMask(['Ahmad Zaki Ali']);
      expect(mask.apply('to AHMAD ZAKI ALI'), 'to [ME]');
      expect(mask.apply('to ALI ZAKI AHMAD'), 'to [ME]');
      expect(mask.apply('to ALI AHMAD ZAKI'), 'to [ME]');
      expect(mask.apply('to AHMAD ZAKI'), 'to AHMAD ZAKI');
    });

    test('My accounts and the profile name together; longest first', () {
      final mask = NameMask(['HENSON', 'Zein Henson', '  ']);
      expect(mask.apply('ZEIN HENSON and HENSON'), '[ME] and [ME]');
    });

    test('names with regex characters are taken literally', () {
      final mask = NameMask(['A.B (M) SDN']);
      expect(mask.apply('to A.B (M) SDN'), 'to [ME]');
      expect(mask.apply('to AxB (M) SDN'), 'to AxB (M) SDN');
    });

    test('no names, or names of one letter: the text stays', () {
      expect(NameMask(const []).apply('RM 5 to X'), 'RM 5 to X');
      expect(NameMask(['X']).apply('RM 5 to X'), 'RM 5 to X');
    });
  });
}
