import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/social.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/media/photo_cropper.dart';
import 'package:bolui/core/widgets/ui/ui.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/repositories/posts_repository.dart';
import 'package:bolui/features/posts/presentation/screens/share_sheet_screen.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/seed.dart';

/// A 1x1 PNG.
const _png = [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

class FakeProcessor implements PhotoProcessor {
  FakeProcessor(this.size);

  int size;
  final paths = <String>[];

  @override
  Future<Uint8List> load(String path) async {
    paths.add(path);
    return Uint8List.fromList(_png);
  }

  @override
  Future<PreparedPhoto> encode(PreparedPhoto crop) async {
    if (size > 5 * 1024 * 1024) {
      throw const ValidationFailure('photoTooLarge');
    }
    return PreparedPhoto(
      bytes: _png,
      contentType: 'image/jpeg',
      width: crop.width,
      height: crop.height,
    );
  }
}

void main() {
  late SocialFakes s;
  late FakeProcessor processor;
  final picks = <bool>[];
  final crops = <List<CropShape>>[];
  setUp(() {
    s = SocialFakes();
    processor = FakeProcessor(1000);
    picks.clear();
    crops.clear();
  });

  List<Object> overrides() => [
    ...s.overrides,
    photoProcessorProvider.overrideWithValue(processor),
    photoPickProvider.overrideWithValue(({required bool camera}) async {
      picks.add(camera);
      return '/tmp/picked.jpg';
    }),
    photoCropProvider.overrideWithValue((context, bytes, shapes) async {
      crops.add(shapes);
      return const PreparedPhoto(
        bytes: _png,
        contentType: 'image/png',
        width: 1080,
        height: 1350,
      );
    }),
  ];

  Future<void> open(WidgetTester tester, TestApp app, String id) async {
    await app.pump(
      tester,
      ShareSheetScreen(paymentId: id),
      extra: overrides().cast(),
    );
    await tester.pumpAndSettle();
  }

  PrimaryButton postButton(WidgetTester tester) =>
      tester.widget<PrimaryButton>(find.byKey(const Key('share-post')));

  appTest('BR-PST-02 the preview: exact amount, shop, category, Spent, date; '
      'never the raw text', (tester, app) async {
    await seedPayment(app.db, 'p1', amount: '1234.50');
    await open(tester, app, 'p1');
    expect(find.text('RM 1,234.50'), findsOneWidget);
    expect(find.text('Jaya Grocer'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Spent'), findsOneWidget);
    expect(find.text('30 Nov 2026'), findsOneWidget);
    expect(find.textContaining('You have SPENT'), findsNothing);
    // Posts last a day, and the sheet says so.
    await tester.scrollUntilVisible(
      find.byKey(const Key('share-visible-for')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(
        'Friends and groups see it for 24 hours. Then it moves to your archive.',
      ),
      findsOneWidget,
    );
  });

  appTest('a payment posted before says Already shared, with its post', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    await seedPayment(app.db, 'p2', name: 'Tealive');
    await s.links.add('p1', 'post-1');
    await open(tester, app, 'p1');
    expect(find.byKey(const Key('share-already-shared')), findsOneWidget);
    expect(find.text('Already shared'), findsOneWidget);
    expect(find.byKey(const Key('share-view-post')), findsOneWidget);
    await open(tester, app, 'p2');
    expect(find.byKey(const Key('share-already-shared')), findsNothing);
  });

  appTest('TC-PST-01 post to Friends and a group with a caption', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    s.groups.groups['g1'] = groupDetail('g1');
    await open(tester, app, 'p1');
    await tester.tap(find.byKey(const Key('share-group-g1')));
    await tester.enterText(
      find.byKey(const Key('share-caption')),
      ' Weekly shop ',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('share-post')));
    await tester.pumpAndSettle();
    final c = s.posts.created.single;
    expect(c['id'], 'id-1');
    expect(c['paymentId'], 'p1');
    expect(c['caption'], 'Weekly shop');
    expect(c['photoKey'], isNull);
    expect(c['friends'], isTrue);
    expect(c['groupIds'], ['g1']);
    expect(find.text('Posted'), findsOneWidget);
    expect(await s.links.postIdsOf('p1'), ['id-1']);
  });

  appTest('BR-PST-04 no audience: Post is off with a hint', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    await open(tester, app, 'p1');
    expect(postButton(tester).onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('share-friends')));
    await tester.pump();
    expect(postButton(tester).onPressed, isNull);
    expect(find.byKey(const Key('share-no-audience')), findsOneWidget);
  });

  appTest('TC-PST-10 the caption counter; 281 characters turns Post off', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    await open(tester, app, 'p1');
    await tester.enterText(find.byKey(const Key('share-caption')), 'x' * 280);
    await tester.pump();
    expect(find.text('280/280'), findsOneWidget);
    expect(postButton(tester).onPressed, isNotNull);
    await tester.enterText(find.byKey(const Key('share-caption')), 'x' * 281);
    await tester.pump();
    expect(find.text('At most 280 characters.'), findsOneWidget);
    expect(postButton(tester).onPressed, isNull);
  });

  appTest('TR-MED-01 a gallery photo is shrunk, uploaded, and its key posted', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    await open(tester, app, 'p1');
    await tester.tap(find.byKey(const Key('share-gallery')));
    await tester.pumpAndSettle();
    expect(picks, [false]);
    expect(processor.paths, ['/tmp/picked.jpg']);
    expect(crops, [CropShape.post]);
    expect(find.byKey(const Key('share-photo')), findsOneWidget);
    await tester.tap(find.byKey(const Key('share-post')));
    await tester.pumpAndSettle();
    expect(s.uploader.uploads, ['posts/me/photo-1.jpg']);
    expect(s.posts.created.single['photoKey'], 'posts/me/photo-1.jpg');
  });

  appTest('a photo the storage refuses says so, not that the post is gone', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    s.uploader.fail['upload'] = const ApiFailure('NOT_FOUND', statusCode: 404);
    await open(tester, app, 'p1');
    await tester.tap(find.byKey(const Key('share-gallery')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('share-post')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('share-error')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(
        "The photo couldn't be uploaded. Try again, or remove it and post "
        'without a photo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('deleted'), findsNothing);
    expect(s.posts.created, isEmpty);
  });

  appTest('BR-PST-03 a photo over 5 MB is refused', (tester, app) async {
    await seedPayment(app.db, 'p1');
    processor.size = 5 * 1024 * 1024 + 1;
    await open(tester, app, 'p1');
    await tester.tap(find.byKey(const Key('share-camera')));
    await tester.pumpAndSettle();
    expect(picks, [true]);
    expect(find.byKey(const Key('share-photo')), findsNothing);
    expect(
      find.text('The photo is over 5 MB. Pick a smaller one.'),
      findsOneWidget,
    );
  });

  appTest('TC-PST-02 an unsynced payment is pushed before posting', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    s.pusher.synced = false;
    await open(tester, app, 'p1');
    await tester.tap(find.byKey(const Key('share-post')));
    await tester.pumpAndSettle();
    expect(s.pusher.pushes, 1);
    expect(s.posts.created, hasLength(1));
  });

  appTest('an error keeps the draft; a second tap sends the same post id', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    s.posts.fail['create'] = const NetworkFailure('offline');
    await open(tester, app, 'p1');
    await tester.tap(find.byKey(const Key('share-post')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('share-error')), findsOneWidget);
    s.posts.fail.clear();
    await tester.tap(find.byKey(const Key('share-post')));
    await tester.pumpAndSettle();
    expect(s.posts.created.single['id'], 'id-1');
  });

  appTest('TC-PST-03 an own transfer cannot be shared', (tester, app) async {
    await seedPayment(app.db, 'p1', ownTransfer: true);
    await open(tester, app, 'p1');
    expect(find.byKey(const Key('share-own-transfer')), findsOneWidget);
    expect(find.byKey(const Key('share-post')), findsNothing);
  });
}
