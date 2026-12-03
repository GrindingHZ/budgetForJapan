import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'slide_page_transitions.dart';
import 'tokens.dart';

/// Material 3 themes built from [BoLuiColors] and [AppText].
abstract final class AppTheme {
  static ThemeData light() => _build(BoLuiColors.light, Brightness.light);

  static ThemeData dark() => _build(BoLuiColors.dark, Brightness.dark);

  static ThemeData _build(BoLuiColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.bgPrimary,
      onPrimary: c.fgOnPrimary,
      primaryContainer: c.bgPrimaryWash,
      onPrimaryContainer: c.fgPrimary,
      secondary: c.fg,
      onSecondary: c.fgInverse,
      secondaryContainer: c.bgSecondary,
      onSecondaryContainer: c.fg,
      tertiary: c.fgWarning,
      onTertiary: c.fgInverse,
      tertiaryContainer: c.bgWarningWash,
      onTertiaryContainer: c.fgWarning,
      error: c.fgNegative,
      onError: c.fgOnPrimary,
      errorContainer: c.bgNegativeWash,
      onErrorContainer: c.fgNegative,
      surface: c.bg,
      onSurface: c.fg,
      onSurfaceVariant: c.fgMuted,
      surfaceDim: c.bgAlternate,
      surfaceBright: c.bg,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.bgElevated,
      surfaceContainer: c.bgAlternate,
      surfaceContainerHigh: c.bgSecondary,
      surfaceContainerHighest: c.bgTertiary,
      outline: c.lineHeavy,
      outlineVariant: c.line,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: c.bgInverse,
      onInverseSurface: c.fgInverse,
      inversePrimary: c.fgPrimaryOnInverse,
      surfaceTint: Colors.transparent,
    );
    final text = const TextTheme(
      displayLarge: AppText.display1,
      displayMedium: AppText.display2,
      displaySmall: AppText.display3,
      headlineLarge: AppText.title1,
      headlineMedium: AppText.title2,
      headlineSmall: AppText.title3,
      titleLarge: AppText.title3,
      titleMedium: AppText.headline,
      titleSmall: AppText.label1,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.legal,
      labelLarge: AppText.label1,
      labelMedium: AppText.caption,
      labelSmall: AppText.legal,
    ).apply(bodyColor: c.fg, displayColor: c.fg);
    const pill = StadiumBorder();
    final inputRadius = BorderRadius.circular(AppRadius.input);
    OutlineInputBorder inputBorder(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: color, width: width),
        );
    final buttonText = AppText.headline;
    const buttonSize = Size(64, AppSize.control);
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpace.s24);
    final overlayOnPrimary = c.fgOnPrimary.withValues(alpha: 0.12);
    final overlayOnBg = c.fg.withValues(alpha: 0.08);
    final dark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.sans,
      textTheme: text,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.line,
      extensions: [c],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SlidePageTransitionsBuilder(),
          TargetPlatform.iOS: SlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: SlidePageTransitionsBuilder(),
          TargetPlatform.linux: SlidePageTransitionsBuilder(),
          TargetPlatform.macOS: SlidePageTransitionsBuilder(),
          TargetPlatform.windows: SlidePageTransitionsBuilder(),
        },
      ),
      iconTheme: IconThemeData(color: c.fg, size: AppSize.iconM),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.fgPrimary,
        selectionColor: c.fgPrimary.withValues(alpha: 0.3),
        selectionHandleColor: c.fgPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.fg,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        scrolledUnderElevation: AppElevation.none,
        centerTitle: true,
        titleTextStyle: AppText.headline.copyWith(color: c.fg),
        iconTheme: IconThemeData(color: c.fg, size: AppSize.iconM),
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: c.bg,
        elevation: AppElevation.none,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.bgPrimary,
          foregroundColor: c.fgOnPrimary,
          disabledBackgroundColor: c.bgPrimaryDisabled,
          disabledForegroundColor: c.fgOnPrimary,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          shape: pill,
          elevation: AppElevation.none,
          overlayColor: overlayOnPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.bgSecondary,
          foregroundColor: c.fg,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          shape: pill,
          elevation: AppElevation.none,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.fg,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          shape: pill,
          side: BorderSide(color: c.bgTertiary),
          overlayColor: overlayOnBg,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.fgPrimary,
          textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w600),
          shape: pill,
          overlayColor: c.fgPrimary.withValues(alpha: 0.08),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.fg,
          overlayColor: overlayOnBg,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.bgPrimary,
        foregroundColor: c.fgOnPrimary,
        elevation: AppElevation.none,
        focusElevation: AppElevation.none,
        hoverElevation: AppElevation.none,
        highlightElevation: AppElevation.none,
        shape: pill,
        extendedTextStyle: buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s16,
          vertical: AppSpace.s16,
        ),
        hintStyle: AppText.body.copyWith(color: c.fgMuted),
        labelStyle: AppText.body.copyWith(color: c.fgMuted),
        floatingLabelStyle: AppText.label1.copyWith(color: c.fgPrimary),
        helperStyle: AppText.label2.copyWith(color: c.fgMuted),
        errorStyle: AppText.label2.copyWith(color: c.fgNegative),
        prefixIconColor: c.fgMuted,
        suffixIconColor: c.fgMuted,
        border: inputBorder(c.lineHeavy, AppSize.borderWidth),
        enabledBorder: inputBorder(c.lineHeavy, AppSize.borderWidth),
        disabledBorder: inputBorder(c.line, AppSize.borderWidth),
        focusedBorder: inputBorder(c.linePrimary, AppSize.focusBorderWidth),
        errorBorder: inputBorder(c.fgNegative, AppSize.borderWidth),
        focusedErrorBorder: inputBorder(c.fgNegative, AppSize.focusBorderWidth),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        height: 64,
        indicatorColor: c.bgPrimaryWash,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: AppSize.iconM,
            color: s.contains(WidgetState.selected) ? c.fgPrimary : c.fgMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => AppText.caption.copyWith(
            color: s.contains(WidgetState.selected) ? c.fgPrimary : c.fgMuted,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.fg,
        unselectedLabelColor: c.fgMuted,
        labelStyle: AppText.headline,
        unselectedLabelStyle: AppText.headline,
        indicatorColor: c.fg,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: c.line,
        overlayColor: WidgetStatePropertyAll(overlayOnBg),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bgElevated,
        modalBackgroundColor: c.bgElevated,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        modalElevation: AppElevation.none,
        modalBarrierColor: c.bgOverlay,
        showDragHandle: true,
        dragHandleColor: c.bgTertiary,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bgElevated,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        barrierColor: c.bgOverlay,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        ),
        titleTextStyle: AppText.title3.copyWith(color: c.fg),
        contentTextStyle: AppText.body.copyWith(color: c.fgMuted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.bgInverse,
        contentTextStyle: AppText.label1.copyWith(color: c.fgInverse),
        actionTextColor: c.fgPrimaryOnInverse,
        elevation: AppElevation.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r12),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: pill,
        side: BorderSide.none,
        backgroundColor: c.bgSecondary,
        selectedColor: c.bgPrimaryWash,
        disabledColor: c.bgAlternate,
        labelStyle: AppText.label1.copyWith(color: c.fg),
        secondaryLabelStyle: AppText.label1.copyWith(color: c.fgPrimary),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s8,
          vertical: AppSpace.s6,
        ),
        showCheckmark: false,
        iconTheme: IconThemeData(color: c.fg, size: AppSize.iconS),
        elevation: AppElevation.none,
        pressElevation: AppElevation.none,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(c.fgOnPrimary),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.bgPrimary : c.bgTertiary,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: const WidgetStatePropertyAll(Icon(null)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? c.bgPrimary
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.fgOnPrimary),
        side: WidgetStateBorderSide.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? BorderSide.none
              : BorderSide(color: c.lineHeavy, width: 1.5),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r4),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.bgPrimary : c.lineHeavy,
        ),
      ),
      dividerTheme: DividerThemeData(color: c.line, space: 1, thickness: 1),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        minVerticalPadding: AppSpace.s12,
        horizontalTitleGap: AppSpace.s12,
        iconColor: c.fg,
        textColor: c.fg,
        titleTextStyle: AppText.body.copyWith(
          color: c.fg,
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: AppText.label2.copyWith(color: c.fgMuted),
        leadingAndTrailingTextStyle: AppText.money(
          AppText.body.copyWith(color: c.fg, fontWeight: FontWeight.w500),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.fgPrimary,
        linearTrackColor: c.bgSecondary,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 4,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.bgElevated,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r12),
        ),
        textStyle: AppText.body.copyWith(color: c.fg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.bgInverse,
          borderRadius: BorderRadius.circular(AppRadius.r8),
        ),
        textStyle: AppText.label2.copyWith(color: c.fgInverse),
      ),
    );
  }
}
