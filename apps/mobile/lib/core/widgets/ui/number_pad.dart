import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import '../../utils/amount_input.dart';

/// 4×3 keypad with large digits. Emits "0"–"9", "." and
/// [AmountInput.backspace]; feed them to [AmountInput.press].
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onKey,
    this.allowDecimal = true,
    this.keyHeight = 64,
  });

  final ValueChanged<String> onKey;

  /// Hides the "." key for whole-number entry.
  final bool allowDecimal;
  final double keyHeight;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['.', '0', AmountInput.backspace],
  ];

  void _press(String key) {
    HapticFeedback.selectionClick();
    onKey(key);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final digit = AppText.money(
      AppText.title2.copyWith(
        fontFamily: AppFonts.sans,
        fontWeight: FontWeight.w500,
      ),
    ).copyWith(color: c.fg);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _rows)
          Row(
            children: [
              for (final k in row)
                Expanded(
                  child: SizedBox(
                    height: keyHeight,
                    child: k == '.' && !allowDecimal
                        ? null
                        : InkResponse(
                            key: Key('numpad-$k'),
                            onTap: () => _press(k),
                            radius: keyHeight * 0.6,
                            highlightShape: BoxShape.circle,
                            child: Center(
                              child: k == AmountInput.backspace
                                  ? Icon(
                                      PhosphorIconsRegular.backspace,
                                      size: 28,
                                      color: c.fg,
                                      semanticLabel:
                                          context.l10n.numberPadBackspace,
                                    )
                                  : Text(k, style: digit),
                            ),
                          ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
