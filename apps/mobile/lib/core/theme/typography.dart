import 'package:flutter/painting.dart';

/// Bundled font families (assets/fonts, SIL OFL 1.1).
abstract final class AppFonts {
  static const sans = 'Inter';

  /// Inter Display: tighter spacing for 28 px and up.
  static const display = 'InterDisplay';
}

/// The CDS type scale set in Inter. Colourless: the theme or the widget
/// applies the colour. Money uses [money] (tabular figures).
abstract final class AppText {
  static const tabular = [FontFeature.tabularFigures()];

  static const display1 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 64,
    height: 72 / 64,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.6,
  );
  static const display2 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 48,
    height: 56 / 48,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
  );
  static const display3 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 40,
    height: 48 / 40,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
  );
  static const title1 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );
  static const title2 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );
  static const title3 = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );
  static const title4 = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.2,
  );
  static const headline = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );
  static const body = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
  );
  static const label1 = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
  );
  static const label2 = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );
  static const caption = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w500,
  );
  static const legal = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w400,
  );

  /// The keypad-entry amount ("5 SGD"), scaled down to fit by [BigAmount].
  static const amountHero = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 80,
    height: 88 / 80,
    fontWeight: FontWeight.w600,
    letterSpacing: -2.4,
    fontFeatures: tabular,
  );

  /// Balances ("S$16.58").
  static const amountLarge = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    fontFeatures: tabular,
  );

  /// [style] with tabular figures, for any amount.
  static TextStyle money(TextStyle style) =>
      style.copyWith(fontFeatures: tabular);
}

/// Deprecated aliases of the v1 type scale, mapped onto [AppText].
abstract final class BoLuiType {
  static const tabular = AppText.tabular;

  /// Deprecated: use [AppText.amountLarge].
  static const display = AppText.amountLarge;

  /// Deprecated: use [AppText.title3].
  static const title = AppText.title3;

  /// Deprecated: use [AppText.body].
  static const body = AppText.body;

  /// Deprecated: use [AppText.label1].
  static const label = AppText.label1;

  /// Deprecated: use [AppText.caption].
  static const caption = AppText.caption;
}
