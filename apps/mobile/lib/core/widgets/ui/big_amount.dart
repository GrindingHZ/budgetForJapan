import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// The keypad amount: muted currency prefix, huge tabular number, optional
/// blinking cursor ("RM 5|"), as money is written everywhere else. Shrinks to
/// fit its width.
class BigAmount extends StatelessWidget {
  const BigAmount({
    super.key,
    required this.amount,
    this.currency,
    this.showCursor = false,
    this.style = AppText.amountHero,
  });

  /// The raw typed text ("1234.5"); grouped for display by [format].
  final String amount;
  final String? currency;
  final bool showCursor;
  final TextStyle style;

  /// "1234567.8" → "1,234,567.8". Keeps a trailing "." and typed decimals;
  /// empty → "0".
  static String format(String raw) {
    if (raw.isEmpty) return '0';
    final dot = raw.indexOf('.');
    final whole = dot < 0 ? raw : raw.substring(0, dot);
    final rest = dot < 0 ? '' : raw.substring(dot);
    final digits = whole.isEmpty ? '0' : whole;
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
      b.write(digits[i]);
    }
    return '$b$rest';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = style.fontSize ?? 80;
    final text = format(amount);
    return Semantics(
      label: [?currency, text].join(' '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (currency != null) ...[
              Text(currency!, style: style.copyWith(color: c.fgMuted)),
              SizedBox(width: size * 0.15),
            ],
            Text(
              text,
              key: const Key('big-amount-number'),
              style: style.copyWith(color: amount.isEmpty ? c.fgMuted : c.fg),
            ),
            if (showCursor)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: size * 0.04),
                child: _Cursor(height: size * 0.85, color: c.fgPrimary),
              ),
          ],
        ),
      ),
    );
  }
}

class _Cursor extends StatefulWidget {
  const _Cursor({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  State<_Cursor> createState() => _CursorState();
}

class _CursorState extends State<_Cursor> with SingleTickerProviderStateMixin {
  late final _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 530),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _blink
        ..stop()
        ..value = 1;
    } else if (!_blink.isAnimating) {
      _blink.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: _blink, curve: Curves.easeInOutCubic),
    child: Container(
      width: 3,
      height: widget.height,
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}
