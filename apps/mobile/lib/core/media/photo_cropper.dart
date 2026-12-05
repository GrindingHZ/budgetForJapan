import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/ui/ui.dart';

/// A fixed crop: the box's ratio and the size the crop is saved at.
enum CropShape {
  /// Instagram's portrait post, 4:5.
  portrait(1080, 1350),

  /// Instagram's landscape post, 1.91:1.
  landscape(1080, 566),

  /// A profile photo: square, shown through a circle.
  avatar(512, 512);

  const CropShape(this.width, this.height);

  final int width;
  final int height;

  double get aspect => width / height;
  bool get circle => this == avatar;

  /// The two post shapes, portrait first.
  static const post = [portrait, landscape];
}

/// A crop as PNG at its shape's size.
class CroppedImage {
  const CroppedImage({
    required this.png,
    required this.width,
    required this.height,
  });

  final Uint8List png;
  final int width;
  final int height;
}

/// The geometry of a crop. The photo is drawn at [scale] (screen px per
/// photo px) with its top-left at an offset from the box's top-left; it
/// always covers the box.
abstract final class CropMath {
  /// How far past the smallest cover scale the photo can zoom.
  static const maxZoom = 5.0;

  /// The largest [aspect] box that fits [area] less [margin], centred.
  static Rect box(Size area, double aspect, {double margin = 16}) {
    final w = (area.width - margin * 2).clamp(1.0, double.infinity);
    final h = (area.height - margin * 2).clamp(1.0, double.infinity);
    final width = w / h > aspect ? h * aspect : w;
    final height = width / aspect;
    return Rect.fromCenter(
      center: area.center(Offset.zero),
      width: width,
      height: height,
    );
  }

  /// The smallest scale at which [image] covers [box].
  static double coverScale(Size image, Size box) {
    final sx = box.width / image.width;
    final sy = box.height / image.height;
    return sx > sy ? sx : sy;
  }

  /// The photo centred in [box] at its cover scale.
  static Offset centred(Size image, Size box, double scale) => Offset(
    (box.width - image.width * scale) / 2,
    (box.height - image.height * scale) / 2,
  );

  /// [offset] moved the least so the photo still covers [box].
  static Offset clamp(Offset offset, Size image, double scale, Size box) {
    // min(): at the cover scale rounding can put the bound a hair above 0.
    final x = math.min(box.width - image.width * scale, 0.0);
    final y = math.min(box.height - image.height * scale, 0.0);
    return Offset(offset.dx.clamp(x, 0.0), offset.dy.clamp(y, 0.0));
  }

  /// The part of the photo inside the box, in photo px.
  static Rect source(Offset offset, double scale, Size box, Size image) {
    final r = Rect.fromLTWH(
      -offset.dx / scale,
      -offset.dy / scale,
      box.width / scale,
      box.height / scale,
    );
    return r.intersect(Offset.zero & image);
  }

  /// Draws [source] of [image] at [shape]'s size and encodes it as PNG.
  static Future<CroppedImage> render(
    ui.Image image,
    Rect source,
    CropShape shape,
  ) async {
    final w = shape.width, h = shape.height;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      source,
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..filterQuality = FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final out = await picture.toImage(w, h);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    out.dispose();
    return CroppedImage(png: data!.buffer.asUint8List(), width: w, height: h);
  }
}

/// Decodes [bytes] and lets the user crop them to one of [shapes]. Null
/// when cancelled or when the bytes are not an image.
Future<CroppedImage?> showPhotoCropper(
  BuildContext context, {
  required Uint8List bytes,
  required List<CropShape> shapes,
}) async {
  if (!context.mounted) return null;
  final ui.Image image;
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } catch (_) {
    return null;
  }
  if (!context.mounted) {
    image.dispose();
    return null;
  }
  final route = MaterialPageRoute<CroppedImage>(
    fullscreenDialog: true,
    builder: (_) => PhotoCropScreen(image: image, shapes: shapes),
  );
  // Painted until the closing slide ends.
  route.completed.whenComplete(image.dispose);
  return Navigator.of(context, rootNavigator: true).push(route);
}

/// Crop a photo to a fixed shape: the box stays put, the photo pans and
/// zooms under it. More than one shape adds a switch. Pops the
/// [CroppedImage]. Always dark, like a camera.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.image, required this.shapes})
    : assert(shapes.length > 0);

  final ui.Image image;
  final List<CropShape> shapes;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  late CropShape _shape = widget.shapes.first;
  Size? _area;
  CropShape? _laidOut;
  Rect _box = Rect.zero;
  double _scale = 1;
  Offset _offset = Offset.zero;
  bool _moving = false;
  bool _saving = false;

  // At the start of a gesture.
  double _startScale = 1;
  Offset _startFocal = Offset.zero;
  Offset _startOffset = Offset.zero;

  Size get _image =>
      Size(widget.image.width.toDouble(), widget.image.height.toDouble());

  double get _minScale => CropMath.coverScale(_image, _box.size);

  /// Fits the box to [area] and centres the photo (a new shape or size).
  void _layout(Size area) {
    if (area == _area && _laidOut == _shape) return;
    _area = area;
    _laidOut = _shape;
    _box = CropMath.box(area, _shape.aspect);
    _scale = _minScale;
    _offset = CropMath.centred(_image, _box.size, _scale);
  }

  void _setShape(CropShape s) => setState(() => _shape = s);

  void _onStart(ScaleStartDetails d) {
    _startScale = _scale;
    _startFocal = d.localFocalPoint - _box.topLeft;
    _startOffset = _offset;
    setState(() => _moving = true);
  }

  void _onUpdate(ScaleUpdateDetails d) {
    final min = _minScale;
    final scale = (_startScale * d.scale).clamp(min, min * CropMath.maxZoom);
    // Keep the photo point under the fingers under the fingers.
    final anchor = (_startFocal - _startOffset) / _startScale;
    final focal = d.localFocalPoint - _box.topLeft;
    setState(() {
      _scale = scale;
      _offset = CropMath.clamp(
        focal - anchor * scale,
        _image,
        scale,
        _box.size,
      );
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final src = CropMath.source(_offset, _scale, _box.size, _image);
    try {
      final out = await CropMath.render(widget.image, src, _shape);
      if (mounted) Navigator.of(context).pop(out);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark(),
      child: Builder(builder: _build),
    );
  }

  Widget _build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Scaffold(
      key: const Key('photo-crop'),
      backgroundColor: c.bg,
      appBar: AppTopBar(nav: TopBarNav.close, title: l.photoCropTitle),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                _layout(box.biggest);
                return GestureDetector(
                  key: const Key('photo-crop-area'),
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: _onStart,
                  onScaleUpdate: _onUpdate,
                  onScaleEnd: (_) => setState(() => _moving = false),
                  child: CustomPaint(
                    size: box.biggest,
                    painter: _CropPainter(
                      image: widget.image,
                      box: _box,
                      scale: _scale,
                      offset: _offset,
                      circle: _shape.circle,
                      grid: _moving,
                      dim: c.bg.withValues(alpha: 0.72),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s16,
                AppSpace.gutter,
                AppSpace.s16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.shapes.length > 1) ...[
                    Center(
                      child: SegmentedTabs<CropShape>(
                        key: const Key('photo-crop-shape'),
                        segments: {
                          for (final s in widget.shapes) s: _label(l, s),
                        },
                        selected: _shape,
                        onChanged: _saving ? (_) {} : _setShape,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                  ],
                  PrimaryButton(
                    key: const Key('photo-crop-done'),
                    label: l.photoCropDone,
                    loading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _label(AppLocalizations l, CropShape s) => switch (s) {
    CropShape.portrait => l.photoCropPortrait,
    CropShape.landscape => l.photoCropLandscape,
    CropShape.avatar => l.photoCropSquare,
  };
}

class _CropPainter extends CustomPainter {
  _CropPainter({
    required this.image,
    required this.box,
    required this.scale,
    required this.offset,
    required this.circle,
    required this.grid,
    required this.dim,
  });

  final ui.Image image;
  final Rect box;
  final double scale;
  final Offset offset;
  final bool circle;
  final bool grid;
  final Color dim;

  @override
  void paint(Canvas canvas, Size size) {
    final w = image.width.toDouble(), h = image.height.toDouble();
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(
        box.left + offset.dx,
        box.top + offset.dy,
        w * scale,
        h * scale,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final hole = Path();
    circle ? hole.addOval(box) : hole.addRect(box);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        hole,
      ),
      Paint()..color = dim,
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white
      ..strokeWidth = 1.5;
    canvas.drawPath(hole, line);
    if (grid) {
      final thin = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..strokeWidth = 1;
      canvas.save();
      canvas.clipPath(hole);
      for (var i = 1; i < 3; i++) {
        final x = box.left + box.width * i / 3;
        final y = box.top + box.height * i / 3;
        canvas.drawLine(Offset(x, box.top), Offset(x, box.bottom), thin);
        canvas.drawLine(Offset(box.left, y), Offset(box.right, y), thin);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.image != image ||
      old.box != box ||
      old.scale != scale ||
      old.offset != offset ||
      old.circle != circle ||
      old.grid != grid ||
      old.dim != dim;
}
