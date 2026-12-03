import 'package:flutter/material.dart';

import 'spectrum.dart';

/// Semantic colour roles (CDS naming), light and dark. Read with
/// `BoLuiColors.of(context)` or `context.colors`.
@immutable
class BoLuiColors extends ThemeExtension<BoLuiColors> {
  const BoLuiColors({
    required this.bg,
    required this.bgAlternate,
    required this.bgSecondary,
    required this.bgTertiary,
    required this.bgElevated,
    required this.bgInverse,
    required this.bgOverlay,
    required this.bgPrimary,
    required this.bgPrimaryPressed,
    required this.bgPrimaryDisabled,
    required this.bgPrimaryWash,
    required this.bgPositive,
    required this.bgPositiveWash,
    required this.bgNegative,
    required this.bgNegativeWash,
    required this.bgWarning,
    required this.bgWarningWash,
    required this.fg,
    required this.fgMuted,
    required this.fgInverse,
    required this.fgOnPrimary,
    required this.fgPrimary,
    required this.fgPrimaryOnInverse,
    required this.fgPositive,
    required this.fgNegative,
    required this.fgWarning,
    required this.line,
    required this.lineHeavy,
    required this.linePrimary,
    required this.needs,
    required this.wants,
    required this.savings,
  });

  /// Screen background.
  final Color bg;

  /// Grey surface for cards, icon circles and search pills.
  final Color bgAlternate;

  /// Secondary buttons, segmented-tab track, resend pill.
  final Color bgSecondary;

  /// Pressed secondary, outlines of empty controls.
  final Color bgTertiary;

  /// Sheets, dialogs and menus (white in light, lifted grey in dark).
  final Color bgElevated;

  /// Selected segmented tab, toasts.
  final Color bgInverse;

  /// Modal barrier.
  final Color bgOverlay;

  /// Filled primary button.
  final Color bgPrimary;

  /// Pressed primary button.
  final Color bgPrimaryPressed;

  /// Disabled primary button (light tint, white label).
  final Color bgPrimaryDisabled;

  /// Tinted pill / selected chip / nav selection circle: 10 % primary over
  /// [bg] (CDS green0 is too faint to read as selected next to white).
  final Color bgPrimaryWash;
  final Color bgPositive;
  final Color bgPositiveWash;
  final Color bgNegative;
  final Color bgNegativeWash;
  final Color bgWarning;
  final Color bgWarningWash;

  /// Body text.
  final Color fg;

  /// Secondary text.
  final Color fgMuted;

  /// Text on [bgInverse].
  final Color fgInverse;

  /// Text on [bgPrimary].
  final Color fgOnPrimary;

  /// Links, selected icons, focus rings.
  final Color fgPrimary;

  /// Links on [bgInverse] (toast actions).
  final Color fgPrimaryOnInverse;
  final Color fgPositive;
  final Color fgNegative;
  final Color fgWarning;

  /// Hairline dividers and card outlines.
  final Color line;

  /// Input borders.
  final Color lineHeavy;

  /// Focused input border.
  final Color linePrimary;

  /// Bucket colours (50/30/20).
  final Color needs;
  final Color wants;
  final Color savings;

  /// Deprecated alias of [fgPrimary].
  Color get primary => fgPrimary;

  /// Deprecated alias of [bgPrimary] (the one main action).
  Color get accent => bgPrimary;

  /// Deprecated alias of [fgOnPrimary].
  Color get onAccent => fgOnPrimary;

  /// Deprecated alias of [bg].
  Color get background => bg;

  /// Deprecated alias of [bgElevated].
  Color get surface => bgElevated;

  /// Deprecated alias of [bgAlternate].
  Color get surfaceVariant => bgAlternate;

  /// Deprecated alias of [fg].
  Color get ink => fg;

  /// Deprecated alias of [fgMuted].
  Color get muted => fgMuted;

  /// Deprecated alias of [fg]: spent amounts are plain text colour.
  Color get spent => fg;

  /// Deprecated alias of [fgPositive].
  Color get received => fgPositive;

  /// Deprecated alias of [fgNegative].
  Color get danger => fgNegative;

  /// Deprecated alias of [fgWarning].
  Color get warn => fgWarning;

  static final light = BoLuiColors(
    bg: LightSpectrum.gray0,
    bgAlternate: LightSpectrum.gray10,
    bgSecondary: LightSpectrum.gray10,
    bgTertiary: LightSpectrum.gray20,
    bgElevated: LightSpectrum.gray0,
    bgInverse: LightSpectrum.gray100,
    bgOverlay: LightSpectrum.gray80.withValues(alpha: 0.33),
    bgPrimary: LightSpectrum.green60,
    bgPrimaryPressed: LightSpectrum.green70,
    bgPrimaryDisabled: LightSpectrum.green15,
    bgPrimaryWash: const Color(0xFFE6F3EE),
    bgPositive: LightSpectrum.green60,
    bgPositiveWash: LightSpectrum.green0,
    bgNegative: LightSpectrum.red60,
    bgNegativeWash: LightSpectrum.red0,
    bgWarning: LightSpectrum.yellow40,
    bgWarningWash: LightSpectrum.yellow0,
    fg: LightSpectrum.gray100,
    fgMuted: LightSpectrum.gray60,
    fgInverse: LightSpectrum.gray0,
    fgOnPrimary: LightSpectrum.gray0,
    fgPrimary: LightSpectrum.green70,
    fgPrimaryOnInverse: DarkSpectrum.green70,
    fgPositive: LightSpectrum.green60,
    fgNegative: LightSpectrum.red60,
    fgWarning: LightSpectrum.yellow70,
    line: LightSpectrum.gray60.withValues(alpha: 0.2),
    lineHeavy: LightSpectrum.gray60.withValues(alpha: 0.66),
    linePrimary: LightSpectrum.green60,
    needs: LightSpectrum.indigo60,
    wants: LightSpectrum.orange50,
    savings: LightSpectrum.teal60,
  );

  static final dark = BoLuiColors(
    bg: DarkSpectrum.gray0,
    bgAlternate: DarkSpectrum.gray5,
    bgSecondary: DarkSpectrum.gray15,
    bgTertiary: DarkSpectrum.gray20,
    bgElevated: DarkSpectrum.gray10,
    bgInverse: DarkSpectrum.gray100,
    bgOverlay: DarkSpectrum.gray0.withValues(alpha: 0.66),
    bgPrimary: DarkSpectrum.green40,
    bgPrimaryPressed: DarkSpectrum.green30,
    bgPrimaryDisabled: DarkSpectrum.green15,
    bgPrimaryWash: const Color(0xFF163027),
    bgPositive: DarkSpectrum.green40,
    bgPositiveWash: DarkSpectrum.green0,
    bgNegative: DarkSpectrum.red40,
    bgNegativeWash: DarkSpectrum.red0,
    bgWarning: DarkSpectrum.yellow70,
    bgWarningWash: DarkSpectrum.yellow0,
    fg: DarkSpectrum.gray100,
    fgMuted: DarkSpectrum.gray60,
    fgInverse: DarkSpectrum.gray0,
    fgOnPrimary: LightSpectrum.gray0,
    fgPrimary: DarkSpectrum.green70,
    fgPrimaryOnInverse: LightSpectrum.green60,
    fgPositive: DarkSpectrum.green60,
    fgNegative: DarkSpectrum.red60,
    fgWarning: DarkSpectrum.yellow60,
    line: DarkSpectrum.gray60.withValues(alpha: 0.2),
    lineHeavy: DarkSpectrum.gray60.withValues(alpha: 0.66),
    linePrimary: DarkSpectrum.green70,
    needs: DarkSpectrum.indigo60,
    wants: DarkSpectrum.orange60,
    savings: DarkSpectrum.teal60,
  );

  static BoLuiColors of(BuildContext context) =>
      Theme.of(context).extension<BoLuiColors>() ?? light;

  @override
  BoLuiColors copyWith() => this;

  @override
  BoLuiColors lerp(ThemeExtension<BoLuiColors>? other, double t) =>
      t < 0.5 ? this : (other as BoLuiColors? ?? this);
}

/// `context.colors` shorthand for [BoLuiColors.of].
extension BoLuiColorsContext on BuildContext {
  BoLuiColors get colors => BoLuiColors.of(this);
}

/// "#E5483B" → Color.
Color colorFromHex(String hex) =>
    Color(0xFF000000 | int.parse(hex.replaceFirst('#', ''), radix: 16));
