import 'package:flutter/material.dart';

/// The colour tokens of docs/design/ui-direction.md, light and dark.
@immutable
class BoLuiColors extends ThemeExtension<BoLuiColors> {
  const BoLuiColors({
    required this.primary,
    required this.accent,
    required this.onAccent,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.ink,
    required this.muted,
    required this.received,
    required this.danger,
    required this.warn,
    required this.needs,
    required this.wants,
    required this.savings,
  });

  final Color primary;
  final Color accent;
  final Color onAccent;
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color ink;
  final Color muted;

  /// Spent amounts are plain [ink].
  Color get spent => ink;
  final Color received;
  final Color danger;
  final Color warn;
  final Color needs;
  final Color wants;
  final Color savings;

  static const light = BoLuiColors(
    primary: Color(0xFF0E7C66),
    accent: Color(0xFFF2A93B),
    onAccent: Color(0xFF2A1D05),
    background: Color(0xFFF7F6F2),
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFEFEDE6),
    ink: Color(0xFF15191E),
    muted: Color(0xFF5D6670),
    received: Color(0xFF13804B),
    danger: Color(0xFFC8372A),
    warn: Color(0xFFA85A00),
    needs: Color(0xFF2F6FDE),
    wants: Color(0xFFE0663A),
    savings: Color(0xFF2BA36B),
  );

  static const dark = BoLuiColors(
    primary: Color(0xFF5ED3B5),
    accent: Color(0xFFF5BC5E),
    onAccent: Color(0xFF2A1D05),
    background: Color(0xFF11161C),
    surface: Color(0xFF1A2129),
    surfaceVariant: Color(0xFF242C36),
    ink: Color(0xFFECEFF3),
    muted: Color(0xFF9BA6B2),
    received: Color(0xFF6FD3A0),
    danger: Color(0xFFFF7B6B),
    warn: Color(0xFFF0B060),
    needs: Color(0xFF6FA0FF),
    wants: Color(0xFFFF9A72),
    savings: Color(0xFF6FD3A0),
  );

  static BoLuiColors of(BuildContext context) =>
      Theme.of(context).extension<BoLuiColors>() ?? light;

  @override
  BoLuiColors copyWith() => this;

  @override
  BoLuiColors lerp(ThemeExtension<BoLuiColors>? other, double t) =>
      t < 0.5 ? this : (other as BoLuiColors? ?? this);
}

/// Spacing (8-pt grid) and shapes (ui-direction.md).
abstract final class BoLuiSpace {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;

  static const double cardRadius = 20;
  static const double chipRadius = 14;
  static const double sheetRadius = 24;
}

/// Type scale (ui-direction.md). Amounts use tabular figures.
abstract final class BoLuiType {
  static const tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w800,
    fontFeatures: tabular,
  );
  static const title = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
  );
  static const body = TextStyle(
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
  );
  static const label = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );
}

/// "#E5483B" → Color.
Color colorFromHex(String hex) =>
    Color(0xFF000000 | int.parse(hex.replaceFirst('#', ''), radix: 16));
