import 'package:bolui/core/widgets/ui/ui.dart';
import 'package:bolui/features/settings/presentation/screens/design_system_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/widgets/ui/ui_harness.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('the design gallery builds every component '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      tester.view.physicalSize = const Size(411, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpUi(
        tester,
        const DesignSystemScreen(),
        dark: dark,
        scaffold: false,
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      for (final type in [
        BoLuiLogo,
        PrimaryButton,
        SecondaryButton,
        TertiaryButton,
        ButtonPair,
        AppTopBar,
        TopSearchBar,
        FlowHeader,
        AppTextField,
        CodeInput,
        ResendCodePill,
        ListCell,
        Sparkline,
        AppCard,
        AmountHeader,
        LineChart,
        PromoCard,
        BigAmount,
        NumberPad,
        AppStepper,
        MetaLine,
        StatusPill,
        EmptyState,
        Skeleton,
        AppNavigationBar,
        BlockingProgressView,
        DonutRing,
        SplitDonut,
        TapHint,
      ]) {
        expect(find.byType(type, skipOffstage: false), findsWidgets);
      }
      expect(
        find.byWidgetPredicate((w) => w is PeriodChips, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => w is SegmentedTabs, skipOffstage: false),
        findsNWidgets(2),
      );
      final scaffold = tester.element(find.byType(Scaffold).first);
      expect(
        Theme.of(scaffold).brightness,
        dark ? Brightness.dark : Brightness.light,
      );

      await tester.tap(find.byKey(const Key('design-dark-switch')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        dark ? Brightness.light : Brightness.dark,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    });
  }
}
