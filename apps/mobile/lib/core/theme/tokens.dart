import 'package:flutter/animation.dart';

export 'colors.dart';
export 'spectrum.dart';
export 'typography.dart';

/// Spacing scale (CDS space 0.25…10 in px). Screens use [gutter] at the sides.
abstract final class AppSpace {
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s56 = 56;
  static const double s64 = 64;
  static const double s80 = 80;

  /// Horizontal screen padding. CDS uses 24; 20 suits 360-dp Android widths.
  static const double gutter = 20;
}

/// Corner radii (CDS borderRadius 100…1000).
abstract final class AppRadius {
  static const double r4 = 4;
  static const double r8 = 8;
  static const double r12 = 12;
  static const double r16 = 16;
  static const double r24 = 24;
  static const double r32 = 32;
  static const double pill = 1000;

  static const double input = r12;
  static const double card = r16;
  static const double cardLarge = r24;
  static const double sheet = r24;
}

/// Flat UI: no shadows, surfaces separate by colour and hairlines.
abstract final class AppElevation {
  static const double none = 0;

  /// Menus and the dragged swipe card only.
  static const double raised = 3;
}

/// Component sizes (CDS interactableHeight, iconSize, avatarSize).
abstract final class AppSize {
  static const double control = 56;
  static const double controlCompact = 40;
  static const double iconS = 16;
  static const double iconM = 24;
  static const double iconL = 32;
  static const double media = 40;
  static const double mediaL = 48;
  static const double borderWidth = 1;
  static const double focusBorderWidth = 2;
}

/// Durations and curves (CDS motion tokens).
abstract final class AppMotion {
  static const fast1 = Duration(milliseconds: 100);
  static const fast2 = Duration(milliseconds: 133);
  static const fast3 = Duration(milliseconds: 150);
  static const moderate1 = Duration(milliseconds: 200);
  static const moderate2 = Duration(milliseconds: 250);
  static const moderate3 = Duration(milliseconds: 300);
  static const slow1 = Duration(milliseconds: 350);
  static const slow2 = Duration(milliseconds: 400);
  static const slow3 = Duration(milliseconds: 500);
  static const slow4 = Duration(milliseconds: 1000);

  static const global = Cubic(0.6, 0, 0.15, 1);
  static const enterExpressive = Cubic(0.33, 0, 0, 1);
  static const enterFunctional = Cubic(0, 0, 0.15, 1);
  static const exitExpressive = Cubic(1, 0, 0.67, 1);
  static const exitFunctional = Cubic(0.6, 0, 1, 1);
}

/// Deprecated aliases of the v1 spacing and shape tokens.
abstract final class BoLuiSpace {
  /// Deprecated: use [AppSpace.s4].
  static const double xs = AppSpace.s4;

  /// Deprecated: use [AppSpace.s8].
  static const double s = AppSpace.s8;

  /// Deprecated: use [AppSpace.s16].
  static const double m = AppSpace.s16;

  /// Deprecated: use [AppSpace.s24].
  static const double l = AppSpace.s24;

  /// Deprecated: use [AppSpace.s32].
  static const double xl = AppSpace.s32;

  /// Deprecated: use [AppRadius.card].
  static const double cardRadius = AppRadius.card;

  /// Deprecated: use [AppRadius.input].
  static const double chipRadius = AppRadius.input;

  /// Deprecated: use [AppRadius.sheet].
  static const double sheetRadius = AppRadius.sheet;
}
