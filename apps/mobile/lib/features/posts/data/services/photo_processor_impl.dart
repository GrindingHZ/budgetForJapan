import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/post.dart';
import '../../domain/repositories/posts_repository.dart';
import '../../domain/rules/share_rules.dart';

/// BR-PST-03 with flutter_image_compress: the picked photo upright for the
/// cropper, then the crop as JPEG of at most 5 MB.
class CompressPhotoProcessor implements PhotoProcessor {
  const CompressPhotoProcessor();

  static const _qualities = [85, 75, 60, 45];

  @override
  Future<Uint8List> load(String path) async {
    Uint8List? out;
    try {
      out = await FlutterImageCompress.compressWithFile(
        path,
        quality: 95,
        format: CompressFormat.jpeg,
        // No scaling: only decode, apply the EXIF rotation and encode.
        minWidth: 1 << 14,
        minHeight: 1 << 14,
      );
    } catch (_) {
      out = null;
    }
    if (out == null || out.isEmpty) {
      throw const ValidationFailure('not_an_image');
    }
    return out;
  }

  @override
  Future<PreparedPhoto> encode(PreparedPhoto crop) async {
    final w = crop.width, h = crop.height;
    if (!ShareRules.fitsEdge(w, h)) {
      throw const ValidationFailure('photoTooLarge');
    }
    Uint8List? out;
    try {
      final png = Uint8List.fromList(crop.bytes);
      for (final q in _qualities) {
        out = await FlutterImageCompress.compressWithList(
          png,
          quality: q,
          format: CompressFormat.jpeg,
          minWidth: w,
          minHeight: h,
        );
        if (out.length <= ShareRules.photoMaxBytes) break;
      }
    } catch (_) {
      throw const ValidationFailure('not_an_image');
    }
    if (out == null || out.length > ShareRules.photoMaxBytes) {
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
