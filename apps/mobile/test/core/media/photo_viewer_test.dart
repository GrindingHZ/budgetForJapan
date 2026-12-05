import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/feed/presentation/widgets/post_card.dart';

import '../../support/harness.dart';
import '../../support/test_images.dart';

void main() {
  /// A post photo of [w] x [h], already downloaded.
  Future<void> pumpPhoto(WidgetTester tester, TestApp app, int w, int h) async {
    final url = 'https://storage.test/posts/$w-$h.jpg';
    final png = (await tester.runAsync(() => testPng(w, h)))!;
    await app.pump(tester, const SizedBox(key: Key('host')));
    await tester.runAsync(
      () => withNetworkImages(
        png,
        () => precacheImage(
          NetworkImage(url),
          tester.element(find.byKey(const Key('host'))),
        ),
      ),
    );
    await app.pump(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: PostPhoto(key: const Key('photo'), url: url, cacheKey: url),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double aspect(WidgetTester tester) => tester
      .widget<AspectRatio>(
        find.descendant(
          of: find.byKey(const Key('photo')),
          matching: find.byType(AspectRatio),
        ),
      )
      .aspectRatio;

  Finder viewer() => find.byKey(const Key('photo-viewer'));

  appTest('a portrait photo shows at 4:5; tap opens it, X closes it', (
    tester,
    app,
  ) async {
    await pumpPhoto(tester, app, 1080, 1350);
    expect(aspect(tester), closeTo(0.8, 1e-9));
    await tester.tap(find.byKey(const Key('photo')));
    await tester.pumpAndSettle();
    expect(viewer(), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byKey(const Key('photo-viewer-close')));
    await tester.pumpAndSettle();
    expect(viewer(), findsNothing);
  });

  appTest('a landscape photo shows at 1.91:1, a tall one at 4:5', (
    tester,
    app,
  ) async {
    await pumpPhoto(tester, app, 1080, 566);
    expect(aspect(tester), closeTo(1080 / 566, 1e-9));
    await pumpPhoto(tester, app, 900, 1600);
    expect(aspect(tester), closeTo(0.8, 1e-9));
  });

  appTest('double tap zooms in and out; swipe down closes', (
    tester,
    app,
  ) async {
    await pumpPhoto(tester, app, 1080, 1350);
    await tester.tap(find.byKey(const Key('photo')));
    await tester.pumpAndSettle();
    final zoom = find.byKey(const Key('photo-viewer-zoom'));
    double scale() => tester
        .widget<InteractiveViewer>(zoom)
        .transformationController!
        .value
        .getMaxScaleOnAxis();

    Future<void> doubleTap() async {
      await tester.tap(zoom);
      await tester.pump(kDoubleTapMinTime);
      await tester.tap(zoom);
      await tester.pumpAndSettle();
    }

    await doubleTap();
    expect(scale(), greaterThan(2));
    await doubleTap();
    expect(scale(), closeTo(1, 1e-6));

    // A short drag springs back; a long one closes.
    await tester.drag(zoom, const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(viewer(), findsOneWidget);
    await tester.drag(zoom, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(viewer(), findsNothing);
  });

  appTest('the thumbnail on my posts opens the photo too', (tester, app) async {
    await app.pump(
      tester,
      const Scaffold(
        body: Center(
          child: PostPhotoThumb(
            key: Key('thumb'),
            url: 'https://storage.test/posts/t.jpg',
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('thumb')));
    await tester.pumpAndSettle();
    expect(viewer(), findsOneWidget);
    await tester.tap(find.byKey(const Key('photo-viewer-close')));
    await tester.pumpAndSettle();
    expect(viewer(), findsNothing);
  });

  appTest('a photo that did not load is not opened', (tester, app) async {
    imageCache.clear();
    await app.pump(
      tester,
      const Scaffold(
        body: PostPhoto(key: Key('photo'), url: 'https://x.test/gone.jpg'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('photo')));
    await tester.pumpAndSettle();
    expect(viewer(), findsNothing);
  });
}
