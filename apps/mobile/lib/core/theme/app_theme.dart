import 'package:flutter/material.dart';

import 'tokens.dart';

/// Material 3 themes from the tokens (ColorScheme.fromSeed overridden).
abstract final class AppTheme {
  static ThemeData light() => _build(BoLuiColors.light, Brightness.light);

  static ThemeData dark() => _build(BoLuiColors.dark, Brightness.dark);

  static ThemeData _build(BoLuiColors c, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.primary,
          brightness: brightness,
        ).copyWith(
          primary: c.primary,
          secondary: c.accent,
          onSecondary: c.onAccent,
          surface: c.surface,
          onSurface: c.ink,
          onSurfaceVariant: c.muted,
          surfaceContainerHighest: c.surfaceVariant,
          error: c.danger,
        );
    final text = const TextTheme(
      displaySmall: BoLuiType.display,
      titleLarge: BoLuiType.title,
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      bodyLarge: BoLuiType.body,
      bodyMedium: BoLuiType.body,
      labelLarge: BoLuiType.label,
      bodySmall: BoLuiType.caption,
    ).apply(bodyColor: c.ink, displayColor: c.ink);
    final chipShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
    );
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
      side: BorderSide(color: scheme.outlineVariant),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      textTheme: text,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: BoLuiType.title.copyWith(color: c.ink),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        backgroundColor: c.surfaceVariant,
        labelStyle: BoLuiType.label.copyWith(color: c.ink),
        side: BorderSide.none,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          minimumSize: const Size(64, 52),
          textStyle: BoLuiType.label.copyWith(fontSize: 15),
          shape: chipShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: chipShape,
          textStyle: BoLuiType.label.copyWith(fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.primary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStatePropertyAll(BoLuiType.caption),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(BoLuiSpace.sheetRadius),
          ),
        ),
        showDragHandle: true,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
          borderSide: BorderSide.none,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
