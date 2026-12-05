import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';

/// The BoLui mark in one colour: a lowercase "b" whose bowl is an empty coin
/// (bô lui, "no money"). Same path as docs/design/brand/bolui_mark.svg and
/// the launcher vector, painted synchronously.
class BoLuiMark extends StatelessWidget {
  const BoLuiMark({
    super.key,
    this.size = 32,
    this.color,
    this.optical = false,
  });

  /// Height; the mark is 17 × 19.
  final double size;

  /// Defaults to the primary colour.
  final Color? color;

  /// Centres the mark by its weight, not its box: the stem and the bowl's
  /// lower half pull it left and down, so it is drawn [opticalShift] units
  /// right and up. For the mark alone in a tile, a circle or the splash; not
  /// beside text, where its box lines up with the letters.
  final bool optical;

  /// In units of the 17 × 19 mark. The launcher vectors use the same shift.
  static const opticalShift = Offset(1, -0.6);

  @override
  Widget build(BuildContext context) => Semantics(
    label: Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    )?.appTitle,
    image: true,
    child: CustomPaint(
      size: Size(size * 17 / 19, size),
      painter: _MarkPainter(
        color ?? _primary(context),
        optical ? opticalShift : Offset.zero,
      ),
    ),
  );

  static Color _primary(BuildContext context) =>
      Theme.of(context).extension<BoLuiColors>()?.fgPrimary ??
      LightSpectrum.green60;
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color, this.shift);

  final Color color;
  final Offset shift;

  // bolui_mark.svg, shifted by (-3.5, -2.5): a stem with a round top, and a
  // ring of radius 7 around a hole of radius 3.
  static final _path = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(0, 2.25)
    ..arcToPoint(const Offset(4.5, 2.25), radius: const Radius.circular(2.25))
    ..lineTo(4.5, 7.6699)
    ..arcToPoint(
      const Offset(4.5, 16.3301),
      radius: const Radius.circular(7),
      largeArc: true,
    )
    ..lineTo(4.5, 19)
    ..lineTo(0, 19)
    ..close()
    ..addOval(Rect.fromCircle(center: const Offset(10, 12), radius: 3));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / 19);
    canvas.translate(shift.dx, shift.dy);
    canvas.drawPath(_path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.color != color || old.shift != shift;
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
          SizedBox(width: height * 0.25),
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
            Center(
              child: BoLuiMark(size: 72, color: Colors.white, optical: true),
            ),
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
