import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/post.dart';
import '../../domain/repositories/posts_repository.dart';
import '../../domain/rules/share_rules.dart';

/// BR-PST-03 with flutter_image_compress: JPEG, long side ≤ 1600 px, ≤ 5 MB.
/// The EXIF rotation is applied, so the size is checked on the output again.
class CompressPhotoProcessor implements PhotoProcessor {
  const CompressPhotoProcessor();

  static const _qualities = [85, 75, 60, 45];

  static Future<(int, int)> _size(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final d = await ui.ImageDescriptor.encoded(buffer);
    final size = (d.width, d.height);
    d.dispose();
    buffer.dispose();
    return size;
  }

  @override
  Future<PreparedPhoto> prepare(String path) async {
    Uint8List? out;
    var w = 0;
    var h = 0;
    try {
      final source = await FlutterImageCompress.compressWithFile(
        path,
        quality: _qualities.first,
        format: CompressFormat.jpeg,
        // No scaling yet: only decode, rotate and encode.
        minWidth: 1 << 14,
        minHeight: 1 << 14,
      );
      if (source == null) throw const ValidationFailure('not_an_image');
      (w, h) = await _size(source);
      out = source;
      for (final q in _qualities) {
        if (ShareRules.fitsEdge(w, h) &&
            out!.length <= ShareRules.photoMaxBytes) {
          break;
        }
        final (tw, th) = ShareRules.targetSize(w, h);
        final next = await FlutterImageCompress.compressWithList(
          out!,
          quality: q,
          format: CompressFormat.jpeg,
          minWidth: tw,
          minHeight: th,
        );
        out = next;
        (w, h) = await _size(next);
      }
    } on Failure {
      rethrow;
    } catch (_) {
      throw const ValidationFailure('not_an_image');
    }
    if (out == null ||
        !ShareRules.fitsEdge(w, h) ||
        out.length > ShareRules.photoMaxBytes) {
      throw const ValidationFailure('photoTooLarge');
    }
    return PreparedPhoto(
      bytes: out,
      contentType: ShareRules.jpeg,
      width: w,
      height: h,
    );
  }

  /// The centre square, at most [ShareRules.avatarEdge] px, as JPEG. The
  /// EXIF rotation is applied first, so the square is of the photo as seen.
  @override
  Future<PreparedPhoto> prepareAvatar(String path) async {
    Uint8List? out;
    var side = 0;
    try {
      final rotated = await FlutterImageCompress.compressWithFile(
        path,
        quality: 95,
        format: CompressFormat.jpeg,
        minWidth: 1 << 14,
        minHeight: 1 << 14,
      );
      if (rotated == null) throw const ValidationFailure('not_an_image');
      final square = await cropSquare(rotated);
      side = square.side;
      for (final q in _qualities) {
        out = await FlutterImageCompress.compressWithList(
          square.png,
          quality: q,
          format: CompressFormat.jpeg,
          minWidth: side,
          minHeight: side,
        );
        if (out.length <= ShareRules.photoMaxBytes) break;
      }
    } on Failure {
      rethrow;
    } catch (_) {
      throw const ValidationFailure('not_an_image');
    }
    if (out == null || out.length > ShareRules.photoMaxBytes) {
      throw const ValidationFailure('photoTooLarge');
    }
    return PreparedPhoto(
      bytes: out,
      contentType: ShareRules.jpeg,
      width: side,
      height: side,
    );
  }

  /// Decodes [encoded] at the size it is needed (the short side at most
  /// [ShareRules.avatarEdge]) and draws its centre square as PNG.
  @visibleForTesting
  static Future<({Uint8List png, int side})> cropSquare(
    Uint8List encoded,
  ) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(encoded);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final w = descriptor.width, h = descriptor.height;
    final short = w < h ? w : h;
    final side = ShareRules.avatarSide(short);
    // Decode already scaled so the short side is [side]: a 12 MP photo is
    // never held at full size.
    final scale = short == 0 ? 1.0 : side / short;
    final codec = await descriptor.instantiateCodec(
      targetWidth: (w * scale).round().clamp(side, 1 << 14),
      targetHeight: (h * scale).round().clamp(side, 1 << 14),
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final crop = ShareRules.centreSquare(image.width, image.height);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      ui.Rect.fromLTWH(
        crop.left.toDouble(),
        crop.top.toDouble(),
        crop.side.toDouble(),
        crop.side.toDouble(),
      ),
      ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final squared = await picture.toImage(side, side);
    final data = await squared.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    squared.dispose();
    image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    if (data == null) throw const ValidationFailure('not_an_image');
    return (png: data.buffer.asUint8List(), side: side);
  }
}
