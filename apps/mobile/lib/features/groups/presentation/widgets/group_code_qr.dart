import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';

/// BR-GRP-02: the group code as a QR (the bare code, scanned on Join).
/// A plain Dialog: AlertDialog measures intrinsic sizes, which the QR's
/// LayoutBuilder does not support.
Future<void> showGroupCodeQr(
  BuildContext context, {
  required String name,
  required String code,
}) => showDialog<void>(
  context: context,
  builder: (context) {
    final l = context.l10n;
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name, style: BoLuiType.title, textAlign: TextAlign.center),
            const SizedBox(height: BoLuiSpace.m),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(BoLuiSpace.s),
              child: SizedBox.square(
                dimension: 220,
                child: QrImageView(
                  key: const Key('group-qr'),
                  data: code,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: BoLuiSpace.s),
            Text(code, style: BoLuiType.title),
            const SizedBox(height: BoLuiSpace.xs),
            Text(l.groupQrHint, textAlign: TextAlign.center),
            const SizedBox(height: BoLuiSpace.s),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.close),
              ),
            ),
          ],
        ),
      ),
    );
  },
);
