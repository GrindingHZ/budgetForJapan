import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';

/// Full-width grey pill: "Resend code in 19s" counting down, then a tappable
/// "Resend code" that restarts the countdown.
class ResendCodePill extends StatefulWidget {
  const ResendCodePill({super.key, required this.onResend, this.seconds = 30});

  final VoidCallback onResend;
  final int seconds;

  @override
  State<ResendCodePill> createState() => _ResendCodePillState();
}

class _ResendCodePillState extends State<ResendCodePill> {
  Timer? _timer;
  late int _left;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _left = widget.seconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final ready = _left <= 0;
    return Material(
      color: c.bgSecondary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: ready
            ? () {
                widget.onResend();
                setState(_start);
              }
            : null,
        child: SizedBox(
          height: AppSpace.s48,
          width: double.infinity,
          child: Center(
            child: Text(
              ready ? l.uiResendCode : l.uiResendCodeIn(_left),
              style: AppText.money(
                AppText.label1,
              ).copyWith(color: ready ? c.fg : c.fgMuted),
            ),
          ),
        ),
      ),
    );
  }
}
