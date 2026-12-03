import 'package:bolui/core/l10n/l10n.dart';
import 'package:bolui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] in a themed, localised app.
Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  bool scaffold = true,
}) => tester.pumpWidget(
  MaterialApp(
    theme: dark ? AppTheme.dark() : AppTheme.light(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: scaffold ? Scaffold(body: child) : child,
  ),
);
