import 'dart:typed_data';
import 'dart:ui' as ui;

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
}
