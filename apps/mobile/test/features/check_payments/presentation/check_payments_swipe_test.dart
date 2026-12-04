import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/theme/tokens.dart';
import 'package:bolui/features/check_payments/presentation/screens/check_payments_screen.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';
import '../../../support/test_db.dart';

/// The swipe of Check payments (Slack Catch up style): the card follows the
/// finger, shows its action, and flies off past the threshold.
void main() {
  late TestApp app;

  // The test phone is 411 wide: the card is 379, so the threshold is 133.
  const card = ValueKey('dismiss-c1');
  const saveOverlay = ValueKey('swipe-save');
  const notOverlay = ValueKey('swipe-not-a-payment');

  Future<void> open(WidgetTester tester) async {
    await app.pump(tester, const CheckPaymentsScreen());
    await tester.pumpAndSettle();
  }

  void check(String description, Future<void> Function(WidgetTester) body) =>
      appTest(description, (tester, a) async {
        app = a;
        await body(tester);
      });

  Future<void> endHold(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  Future<void> twoCards() async {
    await seedCard(app.db, 'c1', createdAt: 1);
    await seedCard(
      app.db,
      'c2',
      amount: '8.00',
      merchant: 'KOPI SATU',
      key: 'kopi satu',
      createdAt: 2,
      postTime: 1796007600000,
    );
  }

  /// Holds the card [dx] to the side, in small moves.
  Future<TestGesture> hold(WidgetTester tester, double dx) async {
    final g = await tester.startGesture(tester.getCenter(find.byKey(card)));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(Offset(dx / 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return g;
  }

  Color overlayColor(WidgetTester tester, Key key) {
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(of: find.byKey(key), matching: find.byType(DecoratedBox))
          .first,
    );
    return (box.decoration as BoxDecoration).color!;
  }

  Future<List<String>> savedShops() async => [
    for (final p in await app.db.select(app.db.payments).get())
      p.counterpartyName,
  ];

  check('dragging right shows Save in green on the card, growing with it', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    expect(find.text('2 left'), findsOneWidget);
    final rest = tester.getCenter(find.byKey(card));
    final g = await hold(tester, 60);
    expect(find.byKey(saveOverlay), findsOneWidget);
    expect(find.byKey(notOverlay), findsNothing);
    expect(
      find.descendant(of: find.byKey(saveOverlay), matching: find.text('Save')),
      findsOneWidget,
    );
    final light = overlayColor(tester, saveOverlay);
    expect(light.withValues(alpha: 1), BoLuiColors.light.bgPrimary);
    expect(light.a, lessThan(0.5));
    // The card follows the finger and tilts.
    expect(tester.getCenter(find.byKey(card)).dx, greaterThan(rest.dx + 30));
    await g.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(overlayColor(tester, saveOverlay).a, greaterThan(light.a));
    await g.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(find.byKey(saveOverlay), findsNothing);
    await g.moveBy(const Offset(40, 0));
    await g.up();
    await tester.pumpAndSettle();
  });

  check('dragging left shows Not a payment in calm grey, not red', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    final g = await hold(tester, -120);
    expect(find.byKey(notOverlay), findsOneWidget);
    expect(find.byKey(saveOverlay), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(notOverlay),
        matching: find.text('Not a payment'),
      ),
      findsOneWidget,
    );
    final color = overlayColor(tester, notOverlay).withValues(alpha: 1);
    expect(color, LightSpectrum.gray80);
    expect(color, isNot(BoLuiColors.light.fgNegative));
    await g.moveBy(const Offset(120, 0));
    await g.up();
    await tester.pumpAndSettle();
  });

  check('let go past the threshold, the card flies off and is held', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    final g = await hold(tester, 320);
    await g.up();
    await tester.pump();
    // It leaves on top while the next card rises into place.
    expect(find.byKey(const ValueKey('leaving-c1')), findsOneWidget);
    expect(find.byKey(const ValueKey('dismiss-c2')), findsOneWidget);
    expect(find.text('1 left'), findsOneWidget);
    expect(find.text('Payment saved: RESTORAN CONTOH'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('leaving-c1')), findsNothing);
    expect(find.text('RM 15.00'), findsNothing);
    await endHold(tester);
    expect(await savedShops(), ['RESTORAN CONTOH']);
  });

  check('let go under the threshold, the card springs back and stays', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    final rest = tester.getRect(find.byKey(card));
    final g = await hold(tester, 100);
    // Still, so it is not a flick.
    await tester.pump(const Duration(milliseconds: 300));
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getRect(find.byKey(card)).left, greaterThan(rest.left));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(card)).left, closeTo(rest.left, 0.5));
    expect(find.byKey(saveOverlay), findsNothing);
    expect(find.text('2 left'), findsOneWidget);
    expect(find.byKey(const Key('undo-snack')), findsNothing);
    expect(find.byKey(const Key('undo-top')), findsNothing);
  });

  check('a quick flick commits from a short distance', (tester) async {
    await twoCards();
    await open(tester);
    await tester.fling(find.byKey(card), const Offset(-80, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text('Not a payment: RESTORAN CONTOH'), findsOneWidget);
    expect(find.text('1 left'), findsOneWidget);
    await endHold(tester);
    expect(await countRows(app.db, 'dropped_notifications'), 1);
  });

  check('passing the threshold clicks once, again only after coming back', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    final clicks = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') clicks.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final g = await hold(tester, -300);
    await g.moveBy(const Offset(-40, 0));
    await tester.pump();
    expect(clicks, ['HapticFeedbackType.selectionClick']);
    await g.moveBy(const Offset(200, 0));
    await tester.pump();
    await g.moveBy(const Offset(-200, 0));
    await tester.pump();
    expect(clicks, hasLength(2));
    await g.moveBy(const Offset(340, 0));
    await g.up();
    await tester.pumpAndSettle();
  });

  check('the Save button plays the same fly-off, Save flashing in', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final leaving = find.byKey(const ValueKey('leaving-c1'));
    expect(leaving, findsOneWidget);
    expect(
      find.descendant(of: leaving, matching: find.byKey(saveOverlay)),
      findsOneWidget,
    );
    expect(find.text('1 left'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(leaving, findsNothing);
    await endHold(tester);
  });

  check('Undo at the top right flies the card back in from where it left', (
    tester,
  ) async {
    await twoCards();
    await open(tester);
    final rest = tester.getRect(find.byKey(card));
    await tester.tap(find.byKey(const Key('not-a-payment')));
    await tester.pumpAndSettle();
    expect(find.text('1 left'), findsOneWidget);
    await tester.tap(find.byKey(const Key('undo-top')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // It comes back from the left, the side Not a payment sent it to.
    expect(tester.getRect(find.byKey(card)).left, lessThan(rest.left - 20));
    expect(find.byKey(notOverlay), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(card)).left, closeTo(rest.left, 0.5));
    expect(find.text('2 left'), findsOneWidget);
    expect(find.byKey(const Key('undo-top')), findsNothing);
    expect(find.byKey(const Key('undo-snack')), findsNothing);
    await endHold(tester);
    expect(await countRows(app.db, 'dropped_notifications'), 0);
    expect(await countRows(app.db, 'pending_payments'), 2);
  });

  check('Undo shows only for the Undo window', (tester) async {
    await twoCards();
    await open(tester);
    expect(find.byKey(const Key('undo-top')), findsNothing);
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('undo-top')), findsOneWidget);
    await endHold(tester);
    expect(find.byKey(const Key('undo-top')), findsNothing);
  });

  check('the last card ends on All caught up, Undo brings it back', (
    tester,
  ) async {
    await seedCard(app.db, 'c1');
    await open(tester);
    await tester.drag(find.byKey(card), const Offset(500, 0));
    await tester.pump();
    // The card flies off before the end shows.
    expect(find.byKey(const ValueKey('leaving-c1')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text("You're all caught up"), findsOneWidget);
    expect(find.byKey(const Key('back-home')), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    await tester.tap(find.byKey(const Key('undo-top')));
    await tester.pumpAndSettle();
    expect(find.byKey(card), findsOneWidget);
    expect(find.text('1 left'), findsOneWidget);
    await endHold(tester);
    expect(await savedShops(), isEmpty);
  });

  check('a right swipe on a card with no direction is refused', (tester) async {
    await seedCard(
      app.db,
      'c1',
      format: 'unknown',
      unclear: true,
      text: 'Refund for payment RM 9.90 is on the way.',
      amount: '9.90',
    );
    await open(tester);
    await tester.drag(find.byKey(card), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(card), findsOneWidget);
    expect(find.text('Spent or received? Pick one to save.'), findsNWidgets(2));
    expect(find.byKey(const Key('undo-top')), findsNothing);
  });

  check('with animations off, every step is instant and still works', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await twoCards();
    await open(tester);
    final rest = tester.getRect(find.byKey(card));
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pump();
    expect(find.byKey(const ValueKey('leaving-c1')), findsNothing);
    expect(tester.getRect(find.byKey(const ValueKey('dismiss-c2'))), rest);
    await tester.tap(find.byKey(const Key('undo-top')));
    await tester.pump();
    expect(tester.getRect(find.byKey(card)), rest);
    // Under the threshold the card is back at once.
    final g = await hold(tester, 100);
    await tester.pump(const Duration(milliseconds: 300));
    await g.up();
    await tester.pump();
    expect(tester.getRect(find.byKey(card)), rest);
    await tester.drag(find.byKey(card), const Offset(-500, 0));
    await tester.pump();
    expect(find.byKey(const ValueKey('leaving-c1')), findsNothing);
    expect(find.text('Not a payment: RESTORAN CONTOH'), findsOneWidget);
    await endHold(tester);
  });

  check('screen readers get Save and Not a payment as card actions', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await twoCards();
    await open(tester);
    final node = tester.getSemantics(find.byKey(card));
    final ids = node.getSemanticsData().customSemanticsActionIds ?? const [];
    final labels = [
      for (final id in ids) CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(labels, containsAll(['Save', 'Not a payment']));
    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: 'Not a payment'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not a payment: RESTORAN CONTOH'), findsOneWidget);
    expect(find.text('1 left'), findsOneWidget);
    await endHold(tester);
    semantics.dispose();
  });
}
