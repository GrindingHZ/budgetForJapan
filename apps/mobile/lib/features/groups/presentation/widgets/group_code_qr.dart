import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';

/// BR-GRP-02: the group code as a QR (the bare code, scanned on Join), in a
/// sheet. The QR sits on white in both themes so any camera reads it.
Future<void> showGroupCodeQr(
  BuildContext context, {
  required String name,
  required String code,
}) => showAppBottomSheet<void>(
  context: context,
  title: name,
  builder: (context) {
    final l = context.l10n;
    final c = context.colors;
    final ink = BoLuiColors.light;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpace.s24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.cardLarge),
              border: dark ? null : Border.all(color: ink.line),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 208,
                  child: QrImageView(
                    key: const Key('group-qr'),
                    data: code,
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.white,
                    eyeStyle: QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: ink.fg,
                    ),
                    dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: ink.fg,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Text(
                  code,
                  style: AppText.money(
                    AppText.title3,
                  ).copyWith(color: ink.fg, letterSpacing: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          Text(
            l.groupQrHint,
            textAlign: TextAlign.center,
            style: AppText.label2.copyWith(color: c.fgMuted),
          ),
          const SizedBox(height: AppSpace.s24),
          SecondaryButton(
            label: l.close,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  },
);
