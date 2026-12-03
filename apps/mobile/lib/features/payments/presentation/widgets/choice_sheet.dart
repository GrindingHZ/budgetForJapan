import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';

/// How a [SheetChoice] looks.
enum SheetChoiceStyle { primary, secondary, destructive }

/// One button of [showChoiceSheet].
class SheetChoice<T> {
  const SheetChoice({
    required this.label,
    required this.value,
    this.key,
    this.style = SheetChoiceStyle.secondary,
  });

  final String label;
  final T value;
  final Key? key;
  final SheetChoiceStyle style;
}

/// A question in a bottom sheet: bold title, muted body, stacked full-width
/// pill buttons. Returns the picked value, or null when dismissed.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  String? body,
  required List<SheetChoice<T>> choices,
}) => showAppBottomSheet<T>(
  context: context,
  title: title,
  builder: (context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (body != null) ...[
          Text(
            body,
            style: AppText.body.copyWith(color: context.colors.fgMuted),
          ),
          const SizedBox(height: AppSpace.s8),
        ],
        for (final ch in choices) ...[
          const SizedBox(height: AppSpace.s12),
          switch (ch.style) {
            SheetChoiceStyle.primary => PrimaryButton(
              key: ch.key,
              label: ch.label,
              onPressed: () => Navigator.pop(context, ch.value),
            ),
            SheetChoiceStyle.secondary => SecondaryButton(
              key: ch.key,
              label: ch.label,
              onPressed: () => Navigator.pop(context, ch.value),
            ),
            SheetChoiceStyle.destructive => SecondaryButton(
              key: ch.key,
              label: ch.label,
              destructive: true,
              onPressed: () => Navigator.pop(context, ch.value),
            ),
          },
        ],
      ],
    ),
  ),
);
