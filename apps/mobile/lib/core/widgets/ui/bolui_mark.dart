import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';

/// The BoLui pocket mark in one colour: the launcher vector's path data
/// (docs/design/brand/bolui_mark.svg), painted synchronously.
class BoLuiMark extends StatelessWidget {
  const BoLuiMark({super.key, this.size = 32, this.color});

  /// Width; the mark is 16 × 15.
  final double size;

  /// Defaults to the primary colour.
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    )?.appTitle,
    image: true,
    child: CustomPaint(
      size: Size(size, size * 15 / 16),
      painter: _MarkPainter(color ?? _primary(context)),
    ),
  );

  static Color _primary(BuildContext context) =>
      Theme.of(context).extension<BoLuiColors>()?.fgPrimary ??
      LightSpectrum.green60;
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);

  final Color color;

  // ic_launcher_foreground.xml: M5,4h14a1,1 0,0 1,1 1v6a8,8 0,0 1,-16 0V5
  // a1,1 0,0 1,1 -1z M8,9l4,4 4,-4 -1.4,-1.4L12,10.2 9.4,7.6z (evenOdd),
  // shifted by (-4, -4).
  static final _path = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(1, 0)
    ..lineTo(15, 0)
    ..arcToPoint(const Offset(16, 1), radius: const Radius.circular(1))
    ..lineTo(16, 7)
    ..arcToPoint(const Offset(0, 7), radius: const Radius.circular(8))
    ..lineTo(0, 1)
    ..arcToPoint(const Offset(1, 0), radius: const Radius.circular(1))
    ..close()
    ..moveTo(4, 5)
    ..lineTo(8, 9)
    ..lineTo(12, 5)
    ..lineTo(10.6, 3.6)
    ..lineTo(8, 6.2)
    ..lineTo(5.4, 3.6)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16);
    canvas.drawPath(_path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

/// The mark followed by the "BoLui" wordmark set in Inter Display.
class BoLuiLogo extends StatelessWidget {
  const BoLuiLogo({super.key, this.height = 28, this.color});

  /// Height of the lockup; the mark and wordmark scale with it.
  final double height;

  /// One colour for both parts; defaults to a primary mark and fg text.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: context.l10n.appTitle,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BoLuiMark(size: height, color: color ?? c.fgPrimary),
          SizedBox(width: height * 0.3),
          _Wordmark(height: height, color: color ?? c.fg),
        ],
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.height, required this.color});

  final double height;
  final Color color;

  // The brand name is never translated, so it is not in the ARB file.
  static const _name = 'BoLui';

  @override
  Widget build(BuildContext context) => Text(
    _name,
    textDirection: TextDirection.ltr,
    style: AppText.title1.copyWith(
      fontSize: height,
      height: 1,
      color: color,
      letterSpacing: -height * 0.02,
    ),
  );
}

/// Launch screen matching the Android splash: primary green, centred white
/// mark, wordmark at the bottom. Needs no theme or localizations, so it can
/// be the very first Flutter frame.
class BoLuiLaunchScreen extends StatelessWidget {
  const BoLuiLaunchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark =
        MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: dark ? DarkSpectrum.green40 : LightSpectrum.green60,
        child: const Stack(
          fit: StackFit.expand,
          children: [
            Center(child: BoLuiMark(size: 72, color: Colors.white)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 88,
              child: Center(child: _Wordmark(height: 22, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
