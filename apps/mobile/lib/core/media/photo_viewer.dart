import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// Opens [image] full screen over the app: pinch and double-tap to zoom,
/// drag to pan, swipe down or the X to close. With [heroTag] the photo flies
/// from the thumbnail wearing the same tag; [aspectRatio] (width / height)
/// sizes the flight so it lands on the photo, not its letterbox.
Future<void> showPhotoViewer(
  BuildContext context, {
  required ImageProvider image,
  Object? heroTag,
  double? aspectRatio,
}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  aspectRatio ??= _loadedAspect(context, image);
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: reduce ? Duration.zero : AppMotion.moderate3,
      reverseTransitionDuration: reduce ? Duration.zero : AppMotion.moderate2,
      pageBuilder: (_, _, _) => PhotoViewerScreen(
        image: image,
        heroTag: heroTag,
        aspectRatio: aspectRatio,
      ),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: AppMotion.global),
        child: child,
      ),
    ),
  );
}

/// The width / height of [image] when it is already loaded, else null.
double? _loadedAspect(BuildContext context, ImageProvider image) {
  final config = createLocalImageConfiguration(context);
  Object? key;
  // Network and memory images give their key at once.
  image.obtainKey(config).then((k) => key = k);
  final status = key == null ? null : imageCache.statusForKey(key!);
  if (status == null || !(status.live || status.keepAlive)) return null;
  double? aspect;
  final stream = image.resolve(config);
  final listener = ImageStreamListener((info, _) {
    final h = info.image.height;
    if (h > 0) aspect = info.image.width / h;
    info.dispose();
  }, onError: (_, _) {});
  // A loaded image calls back at once.
  stream.addListener(listener);
  stream.removeListener(listener);
  return aspect;
}

/// The full-screen photo of [showPhotoViewer].
class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.image,
    this.heroTag,
    this.aspectRatio,
  });

  final ImageProvider image;
  final Object? heroTag;
  final double? aspectRatio;

  /// Past this drag (or a fling) the viewer closes.
  static const dismissDistance = 120.0;

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen>
    with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final _zoom = AnimationController(
    vsync: this,
    duration: AppMotion.moderate2,
  );
  Animation<Matrix4>? _zoomTween;
  Offset _tapAt = Offset.zero;

  /// The swipe-down drag; only while not zoomed.
  double _drag = 0;
  bool _dragging = false;
  bool _closing = false;

  static const _maxScale = 4.0;
  static const _doubleTapScale = 2.5;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final t = _zoomTween;
      if (t != null) _transform.value = t.value;
    });
  }

  @override
  void dispose() {
    _zoom.dispose();
    _transform.dispose();
    super.dispose();
  }

  double get _scale => _transform.value.getMaxScaleOnAxis();

  void _animateTo(Matrix4 end) {
    _zoomTween = Matrix4Tween(
      begin: _transform.value,
      end: end,
    ).animate(CurvedAnimation(parent: _zoom, curve: AppMotion.global));
    _zoom.forward(from: 0);
  }

  void _doubleTap() {
    if (_scale > 1.01) {
      _animateTo(Matrix4.identity());
      return;
    }
    final p = _tapAt;
    const s = _doubleTapScale;
    _animateTo(
      Matrix4.identity()
        ..translateByDouble(-p.dx * (s - 1), -p.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1),
    );
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).maybePop();
  }

  void _onUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount != 1 || _scale > 1.01) return;
    setState(() {
      _dragging = true;
      _drag += d.focalPointDelta.dy;
    });
  }

  void _onEnd(ScaleEndDetails d) {
    if (!_dragging) return;
    final fling = d.velocity.pixelsPerSecond.dy.abs() > 800;
    if (_drag.abs() > PhotoViewerScreen.dismissDistance || fling) {
      _close();
      return;
    }
    setState(() {
      _dragging = false;
      _drag = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final fade = 1 - (_drag.abs() / 400).clamp(0.0, 0.6);
    Widget photo = Image(
      image: widget.image,
      fit: widget.aspectRatio == null ? BoxFit.contain : BoxFit.cover,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Stack(
              fit: StackFit.passthrough,
              children: [
                child,
                const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
      // Scaled down while it flies from a small thumbnail.
      errorBuilder: (context, _, _) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                PhosphorIconsRegular.imageBroken,
                color: Colors.white70,
                size: AppSize.iconL,
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                l.photoViewerFailed,
                style: AppText.label2.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
    if (widget.aspectRatio != null) {
      photo = AspectRatio(aspectRatio: widget.aspectRatio!, child: photo);
    }
    if (widget.heroTag != null) {
      photo = Hero(
        tag: widget.heroTag!,
        flightShuttleBuilder: _shuttle,
        child: photo,
      );
    }
    return Scaffold(
      key: const Key('photo-viewer'),
      backgroundColor: Colors.black.withValues(alpha: fade),
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onDoubleTapDown: (d) => _tapAt = d.localPosition,
            onDoubleTap: _doubleTap,
            child: AnimatedContainer(
              duration: _dragging || reduce
                  ? Duration.zero
                  : AppMotion.moderate1,
              curve: AppMotion.global,
              transform: Matrix4.translationValues(0, _drag, 0),
              child: InteractiveViewer(
                key: const Key('photo-viewer-zoom'),
                transformationController: _transform,
                minScale: 1,
                maxScale: _maxScale,
                onInteractionStart: (_) => _zoom.stop(),
                onInteractionUpdate: _onUpdate,
                onInteractionEnd: _onEnd,
                child: SizedBox.expand(child: Center(child: photo)),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              child: AnimatedOpacity(
                opacity: _dragging ? 0 : 1,
                duration: AppMotion.fast3,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s8),
                  child: IconButton(
                    key: const Key('photo-viewer-close'),
                    tooltip: l.close,
                    onPressed: _close,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.45),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(PhosphorIconsRegular.x),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The thumbnail's card corners open to square on the way in.
  static Widget _shuttle(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    final viewer = direction == HeroFlightDirection.push ? to : from;
    final child = (viewer.widget as Hero).child;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => ClipRRect(
        borderRadius: BorderRadius.circular(
          lerpDouble(AppRadius.card, 0, animation.value)!,
        ),
        child: child,
      ),
    );
  }
}
