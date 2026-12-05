import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [width] x [height] PNG, red on the left half and blue on the right.
/// Call inside `tester.runAsync`.
Future<Uint8List> testPng(int width, int height) async {
  final image = await testImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// The image of [testPng]. Call inside `tester.runAsync`.
Future<ui.Image> testImage(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final w = width.toDouble(), h = height.toDouble();
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w / 2, h),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  canvas.drawRect(
    ui.Rect.fromLTWH(w / 2, 0, w - w / 2, h),
    ui.Paint()..color = const ui.Color(0xFF0000FF),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

/// The size of the encoded image [bytes]. Call inside `tester.runAsync`.
Future<(int, int)> imageSize(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  final size = (image.width, image.height);
  image.dispose();
  codec.dispose();
  return size;
}

/// Runs [body] with every `NetworkImage` download answered with [bytes].
Future<T> withNetworkImages<T>(
  Uint8List bytes,
  Future<T> Function() body,
) async {
  debugNetworkImageHttpClientProvider = () => _Client(bytes);
  try {
    return await body();
  } finally {
    debugNetworkImageHttpClientProvider = null;
  }
}

class _Client extends Fake implements HttpClient {
  _Client(this.bytes);

  final Uint8List bytes;

  @override
  bool autoUncompress = false;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _Request(bytes);
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this.bytes);

  final Uint8List bytes;

  @override
  Future<HttpClientResponse> close() async => _Response(bytes);
}

class _Response extends Fake implements HttpClientResponse {
  _Response(this.bytes);

  final Uint8List bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}
