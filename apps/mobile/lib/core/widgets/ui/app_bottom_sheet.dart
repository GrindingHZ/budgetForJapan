import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// How sheets move: a quick rise that settles softly, a faster drop.
final sheetAnimation = AnimationStyle(
  duration: const Duration(milliseconds: 380),
  curve: Curves.fastEaseInToSlowEaseOut,
  reverseDuration: const Duration(milliseconds: 260),
  reverseCurve: Curves.easeInCubic,
);

/// Opens a modal sheet (radius 24 top, drag handle) with an optional bold
/// title, sized to its content and lifted above the keyboard.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool isDismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: isDismissible,
  sheetAnimationStyle: sheetAnimation,
  builder: (context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  0,
                  AppSpace.gutter,
                  AppSpace.s16,
                ),
                child: Text(title, style: AppText.title3.copyWith(color: c.fg)),
              ),
            Flexible(child: builder(context)),
            const SizedBox(height: AppSpace.s16),
          ],
        ),
      ),
    );
  },
);
