import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/amount_input.dart';

/// A 4×3 number pad for the amount (BR-CHK-08).
class NumberPad extends StatelessWidget {
  const NumberPad({super.key, required this.onKey});

  final ValueChanged<String> onKey;

  static const _keys = [
    '1', '2', '3', //
    '4', '5', '6', //
    '7', '8', '9', //
    '.', '0', AmountInput.backspace,
  ];

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    childAspectRatio: 2.2,
    children: [
      for (final k in _keys)
        InkWell(
          key: Key('pad-$k'),
          borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
          onTap: () => onKey(k),
          child: Center(
            child: k == AmountInput.backspace
                ? Icon(
                    Icons.backspace_outlined,
                    semanticLabel: context.l10n.numberPadBackspace,
                  )
                : Text(k, style: BoLuiType.title.copyWith(fontSize: 24)),
          ),
        ),
    ],
  );
}
