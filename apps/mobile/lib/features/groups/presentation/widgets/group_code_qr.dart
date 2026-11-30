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
        padding: const EdgeInsets.all(SakuSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name, style: SakuType.title, textAlign: TextAlign.center),
            const SizedBox(height: SakuSpace.m),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(SakuSpace.s),
              child: SizedBox.square(
                dimension: 220,
                child: QrImageView(
                  key: const Key('group-qr'),
                  data: code,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: SakuSpace.s),
            Text(code, style: SakuType.title),
            const SizedBox(height: SakuSpace.xs),
            Text(l.groupQrHint, textAlign: TextAlign.center),
            const SizedBox(height: SakuSpace.s),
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
