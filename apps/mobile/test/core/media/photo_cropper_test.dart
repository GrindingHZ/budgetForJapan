import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/media/photo_cropper.dart';

import '../../support/harness.dart';
import '../../support/test_images.dart';

void main() {
  group('CropMath', () {
    test('the box keeps its ratio and fits the area', () {
      final tall = CropMath.box(const Size(400, 800), 4 / 5);
      expect(tall.width, 368);
      expect(tall.height, closeTo(460, 0.01));
      expect(tall.center, const Offset(200, 400));
      final wide = CropMath.box(const Size(400, 800), 1080 / 566);
      expect(wide.width, 368);
      expect(wide.width / wide.height, closeTo(1080 / 566, 1e-9));
      final short = CropMath.box(const Size(800, 300), 4 / 5);
      expect(short.height, 268);
    });

    test('the photo always covers the box', () {
      const image = Size(2000, 1000);
      const box = Size(400, 500);
      final s = CropMath.coverScale(image, box);
      expect(s, 0.5);
      final o = CropMath.centred(image, box, s);
      expect(o, const Offset(-300, 0));
      expect(CropMath.clamp(const Offset(50, 40), image, s, box), Offset.zero);
      expect(
        CropMath.clamp(const Offset(-900, -10), image, s, box),
        const Offset(-600, 0),
      );
      expect(
        CropMath.source(o, s, box, image),
        const Rect.fromLTWH(600, 0, 800, 1000),
      );
    });
  });

  testWidgets('each shape is saved at its fixed size', (tester) async {
    await tester.runAsync(() async {
      final image = await testImage(1600, 1200);
      for (final (shape, w, h) in [
        (CropShape.portrait, 1080, 1350),
        (CropShape.landscape, 1080, 566),
        (CropShape.avatar, 512, 512),
      ]) {
        final out = await CropMath.render(
          image,
          const Rect.fromLTWH(0, 0, 960, 1200),
          shape,
        );
        expect((out.width, out.height), (w, h));
        expect(await imageSize(out.png), (w, h));
      }
      image.dispose();
    });
  });

  group('PhotoCropScreen', () {
    late ui.Image image;
    CroppedImage? result;

    Future<void> open(
      WidgetTester tester,
      TestApp app,
      List<CropShape> shapes,
    ) async {
      image = (await tester.runAsync(() => testImage(1600, 1200)))!;
      addTearDown(image.dispose);
      result = null;
      await app.pump(
        tester,
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async => result = await Navigator.of(context).push(
                MaterialPageRoute<CroppedImage>(
                  fullscreenDialog: true,
                  builder: (_) => PhotoCropScreen(image: image, shapes: shapes),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> done(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('photo-crop-done')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
    }

    appTest('a post crop is portrait 1080 x 1350 by default', (
      tester,
      app,
    ) async {
      await open(tester, app, CropShape.post);
      expect(find.text('Portrait'), findsOneWidget);
      expect(find.text('Landscape'), findsOneWidget);
      // A drag and a pinch never leave the box uncovered.
      await tester.drag(
        find.byKey(const Key('photo-crop-area')),
        const Offset(500, 500),
      );
      await tester.pumpAndSettle();
      await done(tester);
      expect(find.byKey(const Key('photo-crop')), findsNothing);
      expect((result!.width, result!.height), (1080, 1350));
      final size = await tester.runAsync(() => imageSize(result!.png));
      expect(size, (1080, 1350));
    });

    appTest('switching to landscape saves 1080 x 566', (tester, app) async {
      await open(tester, app, CropShape.post);
      await tester.tap(find.text('Landscape'));
      await tester.pumpAndSettle();
      await done(tester);
      expect((result!.width, result!.height), (1080, 566));
    });

    appTest('an avatar is a 512 square, with no shape switch', (
      tester,
      app,
    ) async {
      await open(tester, app, const [CropShape.avatar]);
      expect(find.byKey(const Key('photo-crop-shape')), findsNothing);
      await done(tester);
      expect((result!.width, result!.height), (512, 512));
      final size = await tester.runAsync(() => imageSize(result!.png));
      expect(size, (512, 512));
    });

    appTest('closing returns nothing', (tester, app) async {
      await open(tester, app, CropShape.post);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photo-crop')), findsNothing);
      expect(result, isNull);
    });
  });
}
