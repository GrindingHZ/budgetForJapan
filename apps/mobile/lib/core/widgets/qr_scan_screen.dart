import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(BoLuiSpace.l),
                child: Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? l.scanCameraDenied
                      : l.scanFailed,
                  textAlign: TextAlign.center,
                  style: BoLuiType.body.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
          if (widget.hint != null)
            Positioned(
              left: BoLuiSpace.m,
              right: BoLuiSpace.m,
              bottom: BoLuiSpace.xl,
              child: Text(
                widget.hint!,
                textAlign: TextAlign.center,
                style: BoLuiType.body.copyWith(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
