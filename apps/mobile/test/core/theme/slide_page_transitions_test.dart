import 'package:bolui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPushed(WidgetTester tester, {Widget? body}) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: body ?? const Center(child: Text('second')),
                    ),
                  ),
                ),
                child: const Text('first'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('first'));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  }

  testWidgets('dragging right from the middle of a page goes back', (
    tester,
  ) async {
    await pumpPushed(tester);
    await tester.timedDragFrom(
      const Offset(200, 400),
      const Offset(300, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect(find.text('first'), findsOneWidget);
  });

  testWidgets('a short slow drag springs the page back', (tester) async {
    await pumpPushed(tester);
    await tester.timedDragFrom(
      const Offset(200, 400),
      const Offset(80, 0),
      const Duration(milliseconds: 800),
    );
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    // The gesture is over: the page takes taps and another swipe again.
    await tester.timedDragFrom(
      const Offset(200, 400),
      const Offset(300, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('a quick flick goes back even when short', (tester) async {
    await pumpPushed(tester);
    await tester.flingFrom(const Offset(100, 400), const Offset(120, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('a horizontal control inside the page keeps its own drag', (
    tester,
  ) async {
    var dragged = 0.0;
    await pumpPushed(
      tester,
      body: Column(
        children: [
          const Text('second'),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (d) => dragged += d.primaryDelta!,
            child: const SizedBox(width: 400, height: 200),
          ),
        ],
      ),
    );
    await tester.timedDragFrom(
      const Offset(200, 100),
      const Offset(300, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    expect(dragged, greaterThan(200));
  });
}
