import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// Scans one QR code with the camera (mobile_scanner; CAMERA permission is in
/// the manifest and asked at first use). Pops with the raw value.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key, required this.title, this.hint});

  final String title;
  final String? hint;

  /// Opens the scanner; the scanned text, or null when closed.
  static Future<String?> scan(
    BuildContext context, {
    required String title,
    String? hint,
  }) => Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => QrScanScreen(title: title, hint: hint),
    ),
  );

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final v = b.rawValue;
      if (v != null && v.isNotEmpty) {
        _done = true;
        Navigator.of(context).pop(v);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return QrScanOverlay(
      title: widget.title,
      hint: widget.hint,
      camera: MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
        errorBuilder: (context, error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s32),
            child: Text(
              error.errorCode == MobileScannerErrorCode.permissionDenied
                  ? l.scanCameraDenied
                  : l.scanFailed,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// The scanner chrome over [camera]: dimmed edges around a rounded frame
/// with corner marks, a close X and title on top, the hint below.
class QrScanOverlay extends StatelessWidget {
  const QrScanOverlay({
    super.key,
    required this.title,
    required this.camera,
    this.hint,
  });

  final String title;
  final String? hint;
  final Widget camera;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, box) {
            final side = (box.maxWidth - AppSpace.s64 * 2).clamp(200.0, 300.0);
            final frame = Rect.fromCenter(
              center: Offset(box.maxWidth / 2, box.maxHeight * 0.45),
              width: side,
              height: side,
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(child: camera),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _FramePainter(frame)),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: SizedBox(
                      height: AppSize.control,
                      child: Row(
                        children: [
                          const SizedBox(width: AppSpace.s8),
                          IconButton(
                            key: const Key('qr-scan-close'),
                            tooltip: l.close,
                            color: Colors.white,
                            icon: const Icon(PhosphorIconsRegular.x),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                          Expanded(
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.headline.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSize.control),
                        ],
                      ),
                    ),
                  ),
                ),
                if (hint != null)
                  Positioned(
                    left: AppSpace.s40,
                    right: AppSpace.s40,
                    top: frame.bottom + AppSpace.s32,
                    child: Text(
                      hint!,
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: Colors.white),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.frame);

  final Rect frame;

  static const _radius = AppRadius.r24;
  static const _arm = 36.0;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(frame, const Radius.circular(_radius));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(hole),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );
    // Corner marks: the rounded corners of the hole, with short straight arms.
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final f = frame;
    const r = _radius;
    for (final (corner, dx, dy) in [
      (f.topLeft, 1.0, 1.0),
      (f.topRight, -1.0, 1.0),
      (f.bottomLeft, 1.0, -1.0),
      (f.bottomRight, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(corner.dx, corner.dy + dy * _arm)
        ..lineTo(corner.dx, corner.dy + dy * r)
        ..arcToPoint(
          Offset(corner.dx + dx * r, corner.dy),
          radius: const Radius.circular(r),
          clockwise: dx * dy > 0,
        )
        ..lineTo(corner.dx + dx * _arm, corner.dy);
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}
